import 'dart:typed_data';

enum PostImageLayout {
  auto,
  full,
  split,
  weighted,
  heroLeft,
  heroTop,
  row,
  grid,
  heroTopThree,
  collage,
}

class PostImageCell {
  const PostImageCell({
    required this.imageIndex,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    this.overflowCount,
  });

  final int imageIndex;
  final double left;
  final double top;
  final double width;
  final double height;
  final int? overflowCount;
}

class PostAppendResult<T> {
  const PostAppendResult({required this.kept, required this.overflow});

  final List<T> kept;
  final int overflow;
}

class PostDraftImage {
  const PostDraftImage({this.url, this.bytes})
      : assert(url != null || bytes != null);

  final String? url;
  final Uint8List? bytes;

  bool get isLocal => bytes != null;
}

abstract final class PostImageLayouts {
  static const maxImages = 10;

  static PostImageLayout parse(String? raw) {
    if (raw == null || raw.isEmpty) return PostImageLayout.auto;
    for (final value in PostImageLayout.values) {
      if (value.name == raw) return value;
    }
    return PostImageLayout.auto;
  }

  static PostImageLayout defaultForCount(int count) {
    if (count <= 1) return PostImageLayout.full;
    if (count == 2) return PostImageLayout.split;
    if (count == 3) return PostImageLayout.heroLeft;
    if (count == 4) return PostImageLayout.grid;
    return PostImageLayout.collage;
  }

  static List<PostImageLayout> optionsForCount(int count) {
    switch (count) {
      case 2:
        return const [PostImageLayout.split, PostImageLayout.weighted];
      case 3:
        return const [
          PostImageLayout.heroLeft,
          PostImageLayout.heroTop,
          PostImageLayout.row,
        ];
      case 4:
        return const [PostImageLayout.grid, PostImageLayout.heroTopThree];
      default:
        if (count >= 5) return const [PostImageLayout.collage];
        return const [PostImageLayout.full];
    }
  }

  static PostAppendResult<T> appendCapped<T>(
    List<T> current,
    List<T> incoming, {
    int max = maxImages,
  }) {
    final room = max - current.length;
    if (room <= 0) {
      return PostAppendResult(
        kept: List<T>.from(current),
        overflow: incoming.length,
      );
    }
    if (incoming.length <= room) {
      return PostAppendResult(kept: [...current, ...incoming], overflow: 0);
    }
    return PostAppendResult(
      kept: [...current, ...incoming.take(room)],
      overflow: incoming.length - room,
    );
  }
}

extension PostImageLayoutOps on PostImageLayout {
  PostImageLayout resolve(int count) {
    final options = PostImageLayouts.optionsForCount(count);
    if (this == PostImageLayout.auto || !options.contains(this)) {
      return PostImageLayouts.defaultForCount(count);
    }
    return this;
  }

  List<PostImageCell> cells(int count) {
    if (count <= 0) return const [];
    final resolved = resolve(count);
    switch (resolved) {
      case PostImageLayout.auto:
      case PostImageLayout.full:
        return const [
          PostImageCell(imageIndex: 0, left: 0, top: 0, width: 1, height: 1),
        ];
      case PostImageLayout.split:
        return const [
          PostImageCell(imageIndex: 0, left: 0, top: 0, width: 0.5, height: 1),
          PostImageCell(imageIndex: 1, left: 0.5, top: 0, width: 0.5, height: 1),
        ];
      case PostImageLayout.weighted:
        return const [
          PostImageCell(
            imageIndex: 0,
            left: 0,
            top: 0,
            width: 2 / 3,
            height: 1,
          ),
          PostImageCell(
            imageIndex: 1,
            left: 2 / 3,
            top: 0,
            width: 1 / 3,
            height: 1,
          ),
        ];
      case PostImageLayout.heroLeft:
        return const [
          PostImageCell(
            imageIndex: 0,
            left: 0,
            top: 0,
            width: 2 / 3,
            height: 1,
          ),
          PostImageCell(
            imageIndex: 1,
            left: 2 / 3,
            top: 0,
            width: 1 / 3,
            height: 0.5,
          ),
          PostImageCell(
            imageIndex: 2,
            left: 2 / 3,
            top: 0.5,
            width: 1 / 3,
            height: 0.5,
          ),
        ];
      case PostImageLayout.heroTop:
        return const [
          PostImageCell(
            imageIndex: 0,
            left: 0,
            top: 0,
            width: 1,
            height: 0.6,
          ),
          PostImageCell(
            imageIndex: 1,
            left: 0,
            top: 0.6,
            width: 0.5,
            height: 0.4,
          ),
          PostImageCell(
            imageIndex: 2,
            left: 0.5,
            top: 0.6,
            width: 0.5,
            height: 0.4,
          ),
        ];
      case PostImageLayout.row:
        final width = 1 / count;
        return [
          for (var i = 0; i < count; i++)
            PostImageCell(
              imageIndex: i,
              left: i * width,
              top: 0,
              width: width,
              height: 1,
            ),
        ];
      case PostImageLayout.grid:
        return const [
          PostImageCell(imageIndex: 0, left: 0, top: 0, width: 0.5, height: 0.5),
          PostImageCell(
            imageIndex: 1,
            left: 0.5,
            top: 0,
            width: 0.5,
            height: 0.5,
          ),
          PostImageCell(
            imageIndex: 2,
            left: 0,
            top: 0.5,
            width: 0.5,
            height: 0.5,
          ),
          PostImageCell(
            imageIndex: 3,
            left: 0.5,
            top: 0.5,
            width: 0.5,
            height: 0.5,
          ),
        ];
      case PostImageLayout.heroTopThree:
        return const [
          PostImageCell(
            imageIndex: 0,
            left: 0,
            top: 0,
            width: 1,
            height: 0.55,
          ),
          PostImageCell(
            imageIndex: 1,
            left: 0,
            top: 0.55,
            width: 1 / 3,
            height: 0.45,
          ),
          PostImageCell(
            imageIndex: 2,
            left: 1 / 3,
            top: 0.55,
            width: 1 / 3,
            height: 0.45,
          ),
          PostImageCell(
            imageIndex: 3,
            left: 2 / 3,
            top: 0.55,
            width: 1 / 3,
            height: 0.45,
          ),
        ];
      case PostImageLayout.collage:
        final overflow = count - 4;
        return [
          const PostImageCell(
            imageIndex: 0,
            left: 0,
            top: 0,
            width: 0.5,
            height: 0.5,
          ),
          const PostImageCell(
            imageIndex: 1,
            left: 0.5,
            top: 0,
            width: 0.5,
            height: 0.5,
          ),
          const PostImageCell(
            imageIndex: 2,
            left: 0,
            top: 0.5,
            width: 0.5,
            height: 0.5,
          ),
          PostImageCell(
            imageIndex: 3,
            left: 0.5,
            top: 0.5,
            width: 0.5,
            height: 0.5,
            overflowCount: overflow > 0 ? overflow : null,
          ),
        ];
    }
  }

  String get label {
    switch (this) {
      case PostImageLayout.auto:
        return 'Auto';
      case PostImageLayout.full:
        return 'Full';
      case PostImageLayout.split:
        return 'Split';
      case PostImageLayout.weighted:
        return 'Wide left';
      case PostImageLayout.heroLeft:
        return 'Hero left';
      case PostImageLayout.heroTop:
        return 'Hero top';
      case PostImageLayout.row:
        return 'Row';
      case PostImageLayout.grid:
        return 'Grid';
      case PostImageLayout.heroTopThree:
        return 'Hero + three';
      case PostImageLayout.collage:
        return 'Collage';
    }
  }
}
