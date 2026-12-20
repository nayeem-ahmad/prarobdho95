import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/feedback.dart';
import 'package:prarobdho95/screens/feedback_screen.dart';
import 'package:prarobdho95/theme/app_theme.dart';

FeedbackItem _item({
  required String id,
  required String text,
  String description = '',
  String authorUid = 'u1',
  String authorName = 'Nayeem',
  List<String> upvotedBy = const [],
  FeedbackStatus status = FeedbackStatus.open,
  FeedbackType type = FeedbackType.improvement,
  DateTime? createdAt,
}) {
  return FeedbackItem(
    id: id,
    authorUid: authorUid,
    authorName: authorName,
    text: text,
    description: description,
    type: type,
    createdAt: createdAt ?? DateTime(2026, 12, 12, 9),
    upvotedBy: upvotedBy,
    status: status,
  );
}

Future<void> _pump(
  WidgetTester tester, {
  List<FeedbackItem> items = const [],
  Map<String, List<FeedbackComment>> comments = const {},
  String currentUserId = 'u1',
  bool isAdmin = false,
  Future<void> Function(FeedbackType type, String text, String description)?
      onShare,
  Future<void> Function(String id)? onToggleUpvote,
  Future<void> Function(String id)? onMarkDone,
  Future<void> Function(String id, String text)? onAddComment,
  Future<void> Function(String id)? onDelete,
  ValueChanged<String?>? onHighlightChanged,
  int voteLimit = 3,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: FeedbackScreen(
        items: items,
        commentsByFeedbackId: comments,
        currentUserId: currentUserId,
        isAdmin: isAdmin,
        voteLimit: voteLimit,
        onShare: onShare,
        onToggleUpvote: onToggleUpvote,
        onMarkDone: onMarkDone,
        onAddComment: onAddComment,
        onDelete: onDelete,
        onHighlightChanged: onHighlightChanged,
      ),
    ),
  );
}

void main() {
  testWidgets('empty list invites the member to share feedback', (tester) async {
    await _pump(tester);

    expect(find.text('Feedback'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.textContaining('No feedback yet'), findsOneWidget);
  });

  testWidgets('members see feedback type, can upvote, and have no admin controls',
      (tester) async {
    String? upvoted;
    await _pump(
      tester,
      items: [
        _item(
          id: 's1',
          text: 'Reunion in Dhaka this winter',
          type: FeedbackType.featureRequest,
          upvotedBy: const ['u2'],
        ),
      ],
      onToggleUpvote: (id) async {
        upvoted = id;
      },
    );

    expect(find.text('Reunion in Dhaka this winter'), findsOneWidget);
    expect(find.text('New Feature Request'), findsOneWidget);
    expect(find.textContaining('Nayeem'), findsWidgets);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Mark done'), findsNothing);
    expect(find.text('Comment'), findsNothing);

    await tester.tap(find.byTooltip('Upvote'));
    await tester.pump();
    expect(upvoted, 's1');
  });

  testWidgets('tapping a feedback card reports its id', (tester) async {
    String? highlighted;
    await _pump(
      tester,
      items: [
        _item(id: 's1', text: 'Reunion in Dhaka this winter'),
      ],
      onHighlightChanged: (id) => highlighted = id,
    );

    await tester.tap(find.text('Reunion in Dhaka this winter'));
    expect(highlighted, 's1');
  });

  testWidgets('done feedback stays visible with a Done mark', (tester) async {
    await _pump(
      tester,
      items: [
        _item(
          id: 's1',
          text: 'Blood-donor filter in Directory',
          type: FeedbackType.bugFix,
          status: FeedbackStatus.done,
          upvotedBy: const ['a', 'b'],
        ),
      ],
    );

    expect(find.text('Blood-donor filter in Directory'), findsOneWidget);
    expect(find.text('Bug Fix Request'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('admin can mark done and comment; comments show name and time',
      (tester) async {
    String? doneId;
    String? commentId;
    String? commentText;

    await _pump(
      tester,
      isAdmin: true,
      items: [
        _item(id: 's1', text: 'Reunion in Dhaka this winter'),
      ],
      comments: {
        's1': [
          FeedbackComment(
            id: 'c1',
            feedbackId: 's1',
            authorUid: 'admin1',
            authorName: 'Tamanna',
            text: "We'll look at venues this month.",
            createdAt: DateTime(2026, 12, 14, 10, 32),
          ),
        ],
      },
      onMarkDone: (id) async {
        doneId = id;
      },
      onAddComment: (id, text) async {
        commentId = id;
        commentText = text;
      },
    );

    expect(find.text('Mark done'), findsOneWidget);
    expect(find.text('Tamanna · 14 Dec, 10:32 AM'), findsOneWidget);
    expect(find.text("We'll look at venues this month."), findsOneWidget);

    await tester.tap(find.text('Mark done'));
    await tester.pump();
    expect(doneId, 's1');

    await tester.enterText(find.byType(TextField), 'Booked a hall.');
    await tester.tap(find.text('Comment'));
    await tester.pump();
    expect(commentId, 's1');
    expect(commentText, 'Booked a hall.');
  });

  testWidgets('Share submits type, title, and description and blocks empty title',
      (tester) async {
    FeedbackType? sharedType;
    String? shared;
    String? sharedDescription;
    await _pump(
      tester,
      onShare: (type, text, description) async {
        sharedType = type;
        shared = text;
        sharedDescription = description;
      },
    );

    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();

    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<FeedbackType>));
    await tester.pumpAndSettle();
    expect(find.text('Bug Fix Request'), findsWidgets);
    expect(find.text('Improvement Suggestion'), findsWidgets);
    expect(find.text('New Feature Request'), findsWidgets);
    expect(find.text('Other'), findsWidgets);
    await tester.tap(find.text('Bug Fix Request').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit'));
    await tester.pump();
    expect(shared, isNull);
    expect(find.text('Enter a title'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('feedback-title-field')),
      '  Add a blood-donor filter  ',
    );
    await tester.enterText(
      find.byKey(const Key('feedback-description-field')),
      '  Need it before reunion  ',
    );
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(sharedType, FeedbackType.bugFix);
    expect(shared, 'Add a blood-donor filter');
    expect(sharedDescription, 'Need it before reunion');
  });

  testWidgets('Share allows an empty description', (tester) async {
    String? shared;
    String? sharedDescription;
    await _pump(
      tester,
      onShare: (type, text, description) async {
        shared = text;
        sharedDescription = description;
      },
    );

    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('feedback-title-field')),
      'Add a filter',
    );
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(shared, 'Add a filter');
    expect(sharedDescription, '');
  });

  testWidgets('Bold toolbar wraps selected description text', (tester) async {
    String? sharedDescription;
    await _pump(
      tester,
      onShare: (type, text, description) async {
        sharedDescription = description;
      },
    );

    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('feedback-title-field')),
      'Add a filter',
    );
    await tester.enterText(
      find.byKey(const Key('feedback-description-field')),
      'bold donor',
    );
    final editable = tester.state<EditableTextState>(
      find.descendant(
        of: find.byKey(const Key('feedback-description-field')),
        matching: find.byType(EditableText),
      ),
    );
    editable.userUpdateTextEditingValue(
      const TextEditingValue(
        text: 'bold donor',
        selection: TextSelection(baseOffset: 0, extentOffset: 4),
      ),
      SelectionChangedCause.tap,
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('markdown-bold')));
    await tester.pump();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(sharedDescription, '**bold** donor');
  });

  testWidgets('card shows a two-line plain description preview', (tester) async {
    await _pump(
      tester,
      items: [
        _item(
          id: 's1',
          text: 'Add a blood-donor filter',
          description: '**bold** donor filter for Directory',
        ),
      ],
    );

    expect(find.text('Add a blood-donor filter'), findsOneWidget);
    final preview = find.byKey(const Key('feedback-description-s1'));
    expect(preview, findsOneWidget);
    final previewText = tester.widget<Text>(preview);
    expect(previewText.data, 'bold donor filter for Directory');
    expect(previewText.maxLines, 2);
    expect(find.textContaining('**'), findsNothing);
  });

  testWidgets('tapping the description preview expands rendered markdown',
      (tester) async {
    await _pump(
      tester,
      items: [
        _item(
          id: 's1',
          text: 'Add a blood-donor filter',
          description: '**bold** donor filter',
        ),
      ],
    );

    expect(find.byKey(const Key('feedback-description-md-s1')), findsNothing);
    await tester.tap(find.byKey(const Key('feedback-description-s1')));
    await tester.pump();
    expect(find.byKey(const Key('feedback-description-md-s1')), findsOneWidget);
  });

  testWidgets('upvote sits on the same row as the title', (tester) async {
    await _pump(
      tester,
      items: [
        _item(id: 's1', text: 'Reunion in Dhaka this winter'),
      ],
    );

    final titleTop =
        tester.getRect(find.text('Reunion in Dhaka this winter')).top;
    final voteTop = tester.getRect(find.byTooltip('Upvote')).top;
    expect((titleTop - voteTop).abs(), lessThan(20));
  });

  testWidgets('author can delete open feedback', (tester) async {
    String? deleted;
    await _pump(
      tester,
      currentUserId: 'u1',
      items: [
        _item(id: 's1', text: 'My idea', authorUid: 'u1'),
      ],
      onDelete: (id) async {
        deleted = id;
      },
    );

    await tester.tap(find.byTooltip('Feedback options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(deleted, 's1');
  });

  testWidgets('header shows open votes used of the limit', (tester) async {
    await _pump(
      tester,
      items: [
        _item(id: 'a', text: 'One', upvotedBy: const ['u1']),
        _item(id: 'b', text: 'Two', upvotedBy: const ['u1']),
        _item(id: 'c', text: 'Three'),
      ],
    );

    expect(find.text('2 of 3 votes used'), findsOneWidget);
  });

  testWidgets('at-cap upvote shows a snackbar and does not call through',
      (tester) async {
    String? upvoted;
    await _pump(
      tester,
      items: [
        _item(id: 'a', text: 'One', upvotedBy: const ['u1']),
        _item(id: 'b', text: 'Two', upvotedBy: const ['u1']),
        _item(id: 'c', text: 'Three', upvotedBy: const ['u1']),
        _item(id: 'd', text: 'Four'),
      ],
      onToggleUpvote: (id) async {
        upvoted = id;
      },
    );

    await tester.tap(find.byTooltip('Upvote').last);
    await tester.pump();
    expect(upvoted, isNull);
    expect(
      find.text("You've used your 3 votes. Remove one to vote for this."),
      findsOneWidget,
    );
  });

  testWidgets('unvote still works at the cap', (tester) async {
    String? upvoted;
    await _pump(
      tester,
      items: [
        _item(id: 'a', text: 'One', upvotedBy: const ['u1']),
        _item(id: 'b', text: 'Two', upvotedBy: const ['u1']),
        _item(id: 'c', text: 'Three', upvotedBy: const ['u1']),
      ],
      onToggleUpvote: (id) async {
        upvoted = id;
      },
    );

    await tester.tap(find.byTooltip('Upvote').first);
    await tester.pump();
    expect(upvoted, 'a');
  });

  testWidgets('new upvote on Done does not call through', (tester) async {
    String? upvoted;
    await _pump(
      tester,
      items: [
        _item(
          id: 's1',
          text: 'Already shipped',
          status: FeedbackStatus.done,
        ),
      ],
      onToggleUpvote: (id) async {
        upvoted = id;
      },
    );

    await tester.tap(find.byTooltip('Upvote'));
    await tester.pump();
    expect(upvoted, isNull);
  });

  testWidgets('over-cap header shows the real count', (tester) async {
    await _pump(
      tester,
      items: [
        _item(id: 'a', text: 'One', upvotedBy: const ['u1']),
        _item(id: 'b', text: 'Two', upvotedBy: const ['u1']),
        _item(id: 'c', text: 'Three', upvotedBy: const ['u1']),
        _item(id: 'd', text: 'Four', upvotedBy: const ['u1']),
        _item(id: 'e', text: 'Five', upvotedBy: const ['u1']),
      ],
    );

    expect(find.text('5 of 3 votes used'), findsOneWidget);
  });
}
