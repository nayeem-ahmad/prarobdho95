import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/post_text_background.dart';
import 'package:prarobdho95/widgets/post_background_canvas.dart';
import 'package:prarobdho95/widgets/post_background_picker.dart';
import 'package:prarobdho95/widgets/post_layout_picker.dart';
import 'package:prarobdho95/models/post_image_layout.dart';

void main() {
  testWidgets('background canvas paints text on a keyed canvas', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PostBackgroundCanvas(
            background: PostTextBackground(
              kind: PostTextBackgroundKind.template,
              id: 'sunrise',
            ),
            text: 'Happy reunion!',
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('post-bg-canvas')), findsOneWidget);
    expect(find.text('Happy reunion!'), findsOneWidget);
  });

  testWidgets('background picker exposes none, color, and template keys', (
    tester,
  ) async {
    PostTextBackground? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PostBackgroundPicker(
            selected: selected,
            onSelected: (value) => selected = value,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('post-bg-none')), findsOneWidget);
    expect(find.byKey(const Key('post-bg-terracotta')), findsOneWidget);
    expect(find.byKey(const Key('post-bg-sunrise')), findsOneWidget);

    await tester.tap(find.byKey(const Key('post-bg-terracotta')));
    expect(selected?.id, 'terracotta');
  });

  testWidgets('layout picker shows options for three photos', (tester) async {
    PostImageLayout selected = PostImageLayout.auto;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PostLayoutPicker(
            count: 3,
            selected: selected,
            onSelected: (value) => selected = value,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('post-layout-heroLeft')), findsOneWidget);
    expect(find.byKey(const Key('post-layout-heroTop')), findsOneWidget);
    expect(find.byKey(const Key('post-layout-row')), findsOneWidget);

    await tester.tap(find.byKey(const Key('post-layout-row')));
    expect(selected, PostImageLayout.row);
  });
}
