import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/app_settings.dart';
import 'package:prarobdho95/widgets/app_settings_form.dart';

void main() {
  testWidgets('settings form shows calling, posting, and column controls',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppSettingsForm(
            settings: AppSettings.defaults,
            onSave: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Voice & video calling'), findsOneWidget);
    expect(find.text('Messaging'), findsOneWidget);
    expect(find.text('Members can create posts'), findsOneWidget);
    expect(find.text('Feedback votes per member'), findsOneWidget);
    expect(find.text('Side width'), findsOneWidget);
    expect(find.text('Second column from'), findsOneWidget);
    expect(find.text('Max post columns'), findsOneWidget);
    expect(find.text('Third column from'), findsNothing);
    expect(find.byKey(const Key('settings-save')), findsOneWidget);
  });

  testWidgets('save sends calling off and members can post on', (tester) async {
    AppSettings? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppSettingsForm(
            settings: AppSettings.defaults,
            onSave: (value) => saved = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('settings-calling')));
    await tester.tap(find.byKey(const Key('settings-messaging')));
    await tester.tap(find.byKey(const Key('settings-members-can-post')));
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pump();

    expect(saved?.callingEnabled, isFalse);
    expect(saved?.messagingEnabled, isFalse);
    expect(saved?.membersCanPost, isTrue);
  });

  testWidgets('save sends feedback vote limit from the field', (tester) async {
    AppSettings? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppSettingsForm(
            settings: AppSettings.defaults,
            onSave: (value) => saved = value,
          ),
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('settings-feedback-vote-limit')),
      '4',
    );
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pump();

    expect(saved?.feedbackVoteLimit, 4);
  });

  testWidgets('max 3 shows the third-column field', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppSettingsForm(
            settings: const AppSettings(maxFeedColumns: 3),
            onSave: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Third column from'), findsOneWidget);
    expect(find.byKey(const Key('settings-three-column-min')), findsOneWidget);
  });
}
