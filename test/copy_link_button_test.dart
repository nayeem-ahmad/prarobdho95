import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/widgets/copy_link_button.dart';

void main() {
  testWidgets('copy-link button is present with Copy link tooltip', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CopyLinkButton(path: '/directory/abc'),
        ),
      ),
    );

    expect(find.byKey(const Key('copy-link')), findsOneWidget);
    expect(find.byTooltip('Copy link'), findsOneWidget);
  });
}
