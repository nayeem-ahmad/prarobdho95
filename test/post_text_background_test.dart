import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/post_text_background.dart';

void main() {
  test('canApply is true for short text with no photos or poll', () {
    expect(
      PostTextBackground.canApply(
        text: 'Happy reunion!',
        imageCount: 0,
        hasPoll: false,
      ),
      isTrue,
    );
  });

  test('canApply is false when photos, poll, or text is 121 chars', () {
    expect(
      PostTextBackground.canApply(
        text: 'Hi',
        imageCount: 1,
        hasPoll: false,
      ),
      isFalse,
    );
    expect(
      PostTextBackground.canApply(
        text: 'Hi',
        imageCount: 0,
        hasPoll: true,
      ),
      isFalse,
    );
    expect(
      PostTextBackground.canApply(
        text: 'a' * 121,
        imageCount: 0,
        hasPoll: false,
      ),
      isFalse,
    );
    expect(
      PostTextBackground.canApply(
        text: 'a' * 120,
        imageCount: 0,
        hasPoll: false,
      ),
      isTrue,
    );
  });

  test('catalog has eight colors and eight templates', () {
    expect(PostBackgroundCatalog.colors, hasLength(8));
    expect(PostBackgroundCatalog.templates, hasLength(8));
    expect(
      PostBackgroundCatalog.colors.map((p) => p.id).toSet(),
      {
        'terracotta',
        'rust',
        'navy',
        'gold',
        'forest',
        'charcoal',
        'rose',
        'teal',
      },
    );
    expect(
      PostBackgroundCatalog.templates.map((p) => p.id).toSet(),
      {
        'sunrise',
        'night-sky',
        'clay-mesh',
        'gold-rays',
        'batch-95',
        'waves',
        'diagonals',
        'glow',
      },
    );
  });

  test('gold uses dark foreground; terracotta uses white', () {
    expect(
      PostBackgroundCatalog.byId(PostTextBackgroundKind.color, 'gold')!
          .foreground
          .computeLuminance(),
      lessThan(0.5),
    );
    expect(
      PostBackgroundCatalog.byId(PostTextBackgroundKind.color, 'terracotta')!
          .foreground
          .computeLuminance(),
      greaterThan(0.5),
    );
  });

  test('fromMap round-trips kind and id', () {
    const bg = PostTextBackground(
      kind: PostTextBackgroundKind.template,
      id: 'sunrise',
    );
    expect(PostTextBackground.fromMap(bg.toMap()), bg);
    expect(PostTextBackground.fromMap({'kind': 'color', 'id': 'nope'}), isNull);
  });
}
