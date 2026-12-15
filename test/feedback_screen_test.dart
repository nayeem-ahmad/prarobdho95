import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/feedback.dart';
import 'package:prarobdho95/screens/feedback_screen.dart';
import 'package:prarobdho95/theme/app_theme.dart';

FeedbackItem _item({
  required String id,
  required String text,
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
  Future<void> Function(FeedbackType type, String text)? onShare,
  Future<void> Function(String id)? onToggleUpvote,
  Future<void> Function(String id)? onMarkDone,
  Future<void> Function(String id, String text)? onAddComment,
  Future<void> Function(String id)? onDelete,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: FeedbackScreen(
        items: items,
        commentsByFeedbackId: comments,
        currentUserId: currentUserId,
        isAdmin: isAdmin,
        onShare: onShare,
        onToggleUpvote: onToggleUpvote,
        onMarkDone: onMarkDone,
        onAddComment: onAddComment,
        onDelete: onDelete,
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

  testWidgets('Share submits type and trimmed text and blocks empty input',
      (tester) async {
    FeedbackType? sharedType;
    String? shared;
    await _pump(
      tester,
      onShare: (type, text) async {
        sharedType = type;
        shared = text;
      },
    );

    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();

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
    expect(find.text('Enter your feedback'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  Add a blood-donor filter  ');
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(sharedType, FeedbackType.bugFix);
    expect(shared, 'Add a blood-donor filter');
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
}
