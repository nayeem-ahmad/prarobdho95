import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/admin_tool.dart';
import 'package:prarobdho95/models/feedback.dart';
import 'package:prarobdho95/models/join_request.dart';
import 'package:prarobdho95/models/user_role.dart';
import 'package:prarobdho95/theme/app_theme.dart';
import 'package:prarobdho95/widgets/admin_web_inbox.dart';

JoinRequest _request({
  String uid = 'u1',
  String email = 'ada@example.com',
  String name = 'Ada Lovelace',
  String studentId = '9530101',
  String department = 'CSE',
  bool matchedDirectory = true,
}) {
  return JoinRequest(
    uid: uid,
    email: email,
    displayName: name,
    studentId: studentId,
    department: department,
    status: 'pending',
    matchedDirectory: matchedDirectory,
  );
}

FeedbackItem _feedback({
  String id = 's1',
  String text = 'Directory search is slow',
  String authorName = 'Khaled',
  FeedbackType type = FeedbackType.bugFix,
  List<String> upvotedBy = const ['a', 'b'],
  FeedbackStatus status = FeedbackStatus.open,
}) {
  return FeedbackItem(
    id: id,
    authorUid: 'author',
    authorName: authorName,
    text: text,
    type: type,
    createdAt: DateTime(2026, 12, 12, 9),
    upvotedBy: upvotedBy,
    status: status,
  );
}

Future<void> _pump(
  WidgetTester tester, {
  UserRole role = UserRole.superAdmin,
  String? group,
  List<JoinRequest> pending = const [],
  List<FeedbackItem> feedback = const [],
  Future<void> Function(String uid)? onApprove,
  Future<void> Function(String uid)? onReject,
  Future<void> Function(String id)? onMarkDone,
  ValueChanged<AdminTool>? onOpenTool,
  ValueChanged<String>? onOpenFeedback,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: AdminWebInbox(
          role: role,
          group: group,
          pendingRequests: pending,
          openFeedback: feedback,
          onApprove: onApprove ?? (_) async {},
          onReject: onReject ?? (_) async {},
          onMarkDone: onMarkDone ?? (_) async {},
          onOpenTool: onOpenTool ?? (_) {},
          onOpenFeedback: onOpenFeedback,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('superAdmin sees chips including Clear Data and can approve',
      (tester) async {
    String? approved;
    String? rejected;
    await _pump(
      tester,
      pending: [_request()],
      feedback: [_feedback()],
      onApprove: (uid) async => approved = uid,
      onReject: (uid) async => rejected = uid,
    );

    expect(find.byKey(const Key('admin-web-inbox')), findsOneWidget);
    expect(
      find.byKey(Key('admin-chip-${AdminTool.exportDirectory.name}')),
      findsOneWidget,
    );
    expect(find.byKey(Key('admin-chip-${AdminTool.clearData.name}')), findsOneWidget);
    expect(find.text('Export Directory'), findsOneWidget);
    expect(find.text('Clear Data'), findsOneWidget);
    expect(find.text('Pending approvals'), findsOneWidget);
    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.textContaining('9530101'), findsOneWidget);
    expect(find.textContaining('CSE'), findsOneWidget);
    expect(find.textContaining('ada@example.com'), findsOneWidget);
    expect(find.text('Directory match'), findsOneWidget);
    expect(find.text('Open feedback'), findsOneWidget);
    expect(find.text('Directory search is slow'), findsOneWidget);
    expect(find.text('Bug Fix Request'), findsOneWidget);
    expect(find.textContaining('Khaled'), findsOneWidget);
    expect(find.textContaining('2'), findsWidgets);

    await tester.tap(find.byKey(const Key('admin-approve-u1')));
    await tester.pump();
    expect(approved, 'u1');

    await tester.tap(find.byKey(const Key('admin-reject-u1')));
    await tester.pump();
    expect(rejected, 'u1');
  });

  testWidgets('Done marks feedback and does not open the Feedback tab',
      (tester) async {
    String? done;
    String? opened;
    await _pump(
      tester,
      role: UserRole.admin,
      feedback: [_feedback()],
      onMarkDone: (id) async => done = id,
      onOpenFeedback: (id) => opened = id,
    );

    await tester.tap(find.byKey(const Key('admin-feedback-done-s1')));
    await tester.pump();
    expect(done, 's1');
    expect(opened, isNull);
  });

  testWidgets('tapping a feedback row opens that item', (tester) async {
    String? opened;
    await _pump(
      tester,
      role: UserRole.admin,
      feedback: [_feedback()],
      onOpenFeedback: (id) => opened = id,
    );

    await tester.tap(find.byKey(const Key('admin-feedback-row-s1')));
    await tester.pump();
    expect(opened, 's1');
  });

  testWidgets('empty queues keep chips and show empty copy', (tester) async {
    await _pump(tester, role: UserRole.admin);

    expect(find.text('Members'), findsOneWidget);
    expect(find.text('No pending requests'), findsOneWidget);
    expect(find.text('No open feedback'), findsOneWidget);
    expect(find.byKey(const Key('admin-approvals-column')), findsOneWidget);
    expect(find.byKey(const Key('admin-feedback-column')), findsOneWidget);
  });

  testWidgets('groupAdmin sees Members chip and no inbox columns', (tester) async {
    await _pump(
      tester,
      role: UserRole.groupAdmin,
      group: '3',
      pending: [_request()],
      feedback: [_feedback()],
    );

    expect(find.text('Members'), findsOneWidget);
    expect(find.byKey(const Key('admin-approvals-column')), findsNothing);
    expect(find.byKey(const Key('admin-feedback-column')), findsNothing);
    expect(find.text('Approve'), findsNothing);
    expect(find.text('Done'), findsNothing);
    expect(find.text('Pending approvals'), findsNothing);
  });

  testWidgets('done feedback items are omitted from the inbox', (tester) async {
    await _pump(
      tester,
      role: UserRole.admin,
      feedback: [
        _feedback(id: 'open', text: 'Still open'),
        _feedback(
          id: 'done',
          text: 'Already finished',
          status: FeedbackStatus.done,
        ),
      ],
    );

    expect(find.text('Still open'), findsOneWidget);
    expect(find.text('Already finished'), findsNothing);
  });

  testWidgets('chip tap reports the tool', (tester) async {
    AdminTool? opened;
    await _pump(
      tester,
      onOpenTool: (tool) => opened = tool,
    );

    await tester.tap(find.byKey(Key('admin-chip-${AdminTool.members.name}')));
    await tester.pump();
    expect(opened, AdminTool.members);
  });
}
