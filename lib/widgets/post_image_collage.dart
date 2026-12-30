import 'package:flutter/material.dart';

import '../models/post_image_layout.dart';

class PostImageCollage extends StatelessWidget {
  const PostImageCollage({
    super.key,
    required this.images,
    this.layout = PostImageLayout.auto,
    this.onCellTap,
    this.aspectRatio = 4 / 3,
  });

  final List<PostDraftImage> images;
  final PostImageLayout layout;
  final ValueChanged<int>? onCellTap;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) return const SizedBox.shrink();
    final cells = layout.cells(images.length);
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              key: const Key('post-collage'),
              children: [
                for (final cell in cells)
                  Positioned(
                    left: cell.left * constraints.maxWidth,
                    top: cell.top * constraints.maxHeight,
                    width: cell.width * constraints.maxWidth,
                    height: cell.height * constraints.maxHeight,
                    child: _Cell(
                      image: images[cell.imageIndex],
                      imageIndex: cell.imageIndex,
                      overflowCount: cell.overflowCount,
                      onTap: onCellTap,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.image,
    required this.imageIndex,
    this.overflowCount,
    this.onTap,
  });

  final PostDraftImage image;
  final int imageIndex;
  final int? overflowCount;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('post-collage-cell-$imageIndex'),
      onTap: onTap == null ? null : () => onTap!(imageIndex),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 1),
            ),
            child: _image(),
          ),
          if (overflowCount != null && overflowCount! > 0)
            ColoredBox(
              color: Colors.black54,
              child: Center(
                child: Text(
                  '+$overflowCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _image() {
    final bytes = image.bytes;
    if (bytes != null) {
      return Image.memory(bytes, fit: BoxFit.cover);
    }
    final url = image.url;
    if (url == null || url.isEmpty) {
      return const ColoredBox(color: Color(0xFFE5E7EB));
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return const ColoredBox(
          color: Color(0xFFE5E7EB),
          child: Center(child: Icon(Icons.broken_image)),
        );
      },
    );
  }
}
