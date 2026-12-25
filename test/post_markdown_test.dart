import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/widgets/markdown_composer.dart';
import 'package:prarobdho95/widgets/post_markdown.dart';

void main() {
  testWidgets('PostMarkdown renders bold without showing markers', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PostMarkdown(
            data: 'Hello **batch**',
            style: TextStyle(fontSize: 15),
          ),
        ),
      ),
    );

    expect(find.byType(MarkdownBody), findsOneWidget);
    expect(find.textContaining('batch'), findsOneWidget);
    expect(find.textContaining('**'), findsNothing);
  });

  testWidgets('PostMarkdown clamps collapsed text to a plain preview',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 200,
            child: PostMarkdown(
              data: '**Picnic** this year with the whole batch in Dhaka',
              maxLines: 3,
            ),
          ),
        ),
      ),
    );

    final preview = tester.widget<Text>(find.byType(Text));
    expect(preview.data, 'Picnic this year with the whole batch in Dhaka');
    expect(preview.maxLines, 3);
    expect(find.byType(MarkdownBody), findsNothing);
  });

  testWidgets('post composer field uses post-text-field without a Description label',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkdownComposer(
            controller: controller,
            fieldKey: const Key('post-text-field'),
            labelText: null,
            hint: "What's on your mind?",
            minLines: 5,
            maxLines: null,
            maxLength: null,
            border: InputBorder.none,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('post-text-field')), findsOneWidget);
    expect(find.byKey(const Key('markdown-bold')), findsOneWidget);
    expect(find.text('Description'), findsNothing);
    expect(find.text("What's on your mind?"), findsOneWidget);
  });
}
