import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/post_image_layout.dart';
import 'package:prarobdho95/widgets/post_image_collage.dart';

final _png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

List<PostDraftImage> _images(int count) => [
      for (var i = 0; i < count; i++) PostDraftImage(bytes: _png),
    ];

void main() {
  testWidgets('collage of 5 exposes four cells and +1 on cell 3', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PostImageCollage(
            images: _images(5),
            layout: PostImageLayout.collage,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('post-collage')), findsOneWidget);
    expect(find.byKey(const Key('post-collage-cell-0')), findsOneWidget);
    expect(find.byKey(const Key('post-collage-cell-3')), findsOneWidget);
    expect(find.byKey(const Key('post-collage-cell-4')), findsNothing);
    expect(find.text('+1'), findsOneWidget);
  });

  testWidgets('hero-left of 3 exposes three cells', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PostImageCollage(
            images: _images(3),
            layout: PostImageLayout.heroLeft,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('post-collage-cell-0')), findsOneWidget);
    expect(find.byKey(const Key('post-collage-cell-1')), findsOneWidget);
    expect(find.byKey(const Key('post-collage-cell-2')), findsOneWidget);
  });
}
