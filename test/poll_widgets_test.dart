import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/poll.dart';
import 'package:prarobdho95/widgets/poll_composer.dart';
import 'package:prarobdho95/widgets/post_poll_card.dart';

Poll samplePoll({
  bool allowMultiple = false,
  bool allowAddOptions = false,
  bool closed = false,
}) =>
    Poll(
      allowMultiple: allowMultiple,
      allowAddOptions: allowAddOptions,
      closed: closed,
      options: const [
        PollOption(
          id: 'a',
          text: 'Friday',
          createdByUid: 'author',
          voterUids: ['u1', 'u2'],
        ),
        PollOption(
          id: 'b',
          text: 'Saturday',
          createdByUid: 'author',
          voterUids: ['u1'],
        ),
      ],
    );

void main() {
  testWidgets('composer starts with two options and can add up to 10', (tester) async {
    var optionCount = 2;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PollComposer(
          optionControllers: List.generate(optionCount, (_) => TextEditingController()),
          allowMultiple: false,
          allowAddOptions: true,
          closesAt: null,
          onAllowMultiple: (_) {},
          onAllowAddOptions: (_) {},
          onClosesAt: (_) {},
          onAddOption: () => optionCount += 1,
          onRemoveOption: (_) {},
        ),
      ),
    ));

    expect(find.text('Option 1'), findsOneWidget);
    expect(find.text('Option 2'), findsOneWidget);
    expect(find.text('Add option'), findsOneWidget);
  });

  testWidgets('composer hides add option at the cap of 10', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: PollComposer(
            optionControllers: List.generate(10, (_) => TextEditingController()),
            allowMultiple: false,
            allowAddOptions: false,
            closesAt: null,
            onAllowMultiple: (_) {},
            onAllowAddOptions: (_) {},
            onClosesAt: (_) {},
            onAddOption: () {},
            onRemoveOption: (_) {},
          ),
        ),
      ),
    ));

    expect(find.text('Add option'), findsNothing);
    expect(find.text('Option 10'), findsOneWidget);
  });

  testWidgets('poll card shows counts, selection, and add-option when allowed',
      (tester) async {
    String? voted;
    String? added;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PostPollCard(
          poll: samplePoll(allowAddOptions: true),
          currentUserUid: 'u2',
          canManage: false,
          onVote: (id) => voted = id,
          onAddOption: (text) => added = text,
        ),
      ),
    ));

    expect(find.text('Friday'), findsOneWidget);
    expect(find.text('Saturday'), findsOneWidget);
    expect(find.text('2 votes'), findsOneWidget);
    expect(find.text('3 votes'), findsNothing);

    await tester.tap(find.text('Saturday'));
    expect(voted, 'b');

    expect(find.text('Add an option'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Sunday');
    await tester.tap(find.text('Add'));
    expect(added, 'Sunday');
  });

  testWidgets('closed poll is not tappable and hides add option', (tester) async {
    var voted = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PostPollCard(
          poll: samplePoll(closed: true),
          currentUserUid: 'u2',
          canManage: true,
          onVote: (_) => voted = true,
          onAddOption: (_) {},
        ),
      ),
    ));

    expect(find.text('Voting closed'), findsOneWidget);
    expect(find.text('Add an option'), findsNothing);
    expect(find.text('Close poll'), findsNothing);
    await tester.tap(find.text('Friday'));
    expect(voted, isFalse);
  });
}
