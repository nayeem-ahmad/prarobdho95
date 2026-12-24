import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/widgets/profile_section_card.dart';

void main() {
  testWidgets('section title fits a 260px Directory details pane', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(260, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 260,
            child: ProfileSectionCard(
              title: 'Professional Information',
              icon: Icons.work,
              children: const [Text('Engineer')],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Professional Information'), findsOneWidget);
    expect(find.text('Engineer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
