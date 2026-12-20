import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/app_settings.dart';
import 'package:prarobdho95/widgets/app_settings_form.dart';

Future<void> pumpForm(
  WidgetTester tester, {
  AppSettings settings = AppSettings.defaults,
  ValueChanged<AppSettings>? onSave,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AppSettingsForm(
          settings: settings,
          onSave: onSave ?? (_) {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('settings form shows calling, posting, and column controls',
      (tester) async {
    await pumpForm(tester);

    expect(find.text('Voice & video calling'), findsOneWidget);
    expect(find.text('On the app (Android & iOS)'), findsOneWidget);
    expect(find.text('On the web'), findsOneWidget);
    expect(find.text('Includes browsers on phones.'), findsOneWidget);
    expect(find.text('Messaging'), findsOneWidget);
    expect(find.text('Members can create posts'), findsOneWidget);
    expect(find.text('Feedback votes per member'), findsOneWidget);
    expect(find.text('Feed activity'), findsOneWidget);
    expect(find.text('Auto activity updates'), findsOneWidget);
    expect(find.text('New member joined'), findsOneWidget);
    expect(find.text('Profile photo added'), findsOneWidget);
    expect(find.text('Profile updated'), findsOneWidget);
    expect(find.text('Member milestones'), findsOneWidget);
    expect(find.text('Side width'), findsOneWidget);
    expect(find.text('Second column from'), findsOneWidget);
    expect(find.text('Max post columns'), findsOneWidget);
    expect(find.text('Third column from'), findsNothing);
    expect(find.byKey(const Key('settings-save')), findsOneWidget);
  });

  testWidgets('save sends calling off and members can post on', (tester) async {
    AppSettings? saved;
    await pumpForm(tester, onSave: (value) => saved = value);

    await tester.tap(find.byKey(const Key('settings-calling')));
    await tester.tap(find.byKey(const Key('settings-messaging')));
    await tester.tap(find.byKey(const Key('settings-members-can-post')));
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pump();

    expect(saved?.callingEnabled, isFalse);
    expect(saved?.callingEnabledOnWeb, isFalse);
    expect(saved?.messagingEnabled, isFalse);
    expect(saved?.membersCanPost, isTrue);
  });

  testWidgets('save sends web calling on', (tester) async {
    AppSettings? saved;
    await pumpForm(tester, onSave: (value) => saved = value);

    await tester.tap(find.byKey(const Key('settings-calling-web')));
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pump();

    expect(saved?.callingEnabled, isTrue);
    expect(saved?.callingEnabledOnWeb, isTrue);
  });

  testWidgets('save sends feedback vote limit from the field', (tester) async {
    AppSettings? saved;
    await pumpForm(tester, onSave: (value) => saved = value);

    await tester.enterText(
      find.byKey(const Key('settings-feedback-vote-limit')),
      '4',
    );
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pump();

    expect(saved?.feedbackVoteLimit, 4);
  });

  testWidgets('save sends feed activity master off and grouping on',
      (tester) async {
    AppSettings? saved;
    await pumpForm(tester, onSave: (value) => saved = value);

    await tester.tap(find.byKey(const Key('settings-feed-activity')));
    await tester.tap(find.byKey(const Key('settings-activity-joined-grouped')));
    await tester.tap(find.byKey(const Key('settings-activity-updated')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('settings-activity-cooldown')),
      '12',
    );
    await tester.tap(find.byKey(const Key('settings-save')));
    await tester.pump();

    expect(saved?.feedActivityEnabled, isFalse);
    expect(saved?.activityNewMemberGrouped, isTrue);
    expect(saved?.activityProfileUpdated, isTrue);
    expect(saved?.activityProfileCooldownHours, 12);
  });

  testWidgets('max 3 shows the third-column field', (tester) async {
    await pumpForm(tester, settings: const AppSettings(maxFeedColumns: 3));

    expect(find.text('Third column from'), findsOneWidget);
    expect(find.byKey(const Key('settings-three-column-min')), findsOneWidget);
  });
}
