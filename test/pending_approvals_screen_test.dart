import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/join_request.dart';
import 'package:prarobdho95/screens/pending_approvals_screen.dart';
import 'package:prarobdho95/theme/app_theme.dart';

void main() {
  testWidgets('admin sees pending members and can approve or reject', (tester) async {
    String? approved;
    String? rejected;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: PendingApprovalsScreen(
          requests: [
            JoinRequest(
              uid: 'u1',
              email: 'ada@example.com',
              displayName: 'Ada Lovelace',
              studentId: '95301023',
              department: 'CSE',
              status: 'pending',
              matchedDirectory: true,
            ),
          ],
          onApprove: (uid) async {
            approved = uid;
          },
          onReject: (uid, {String? reason}) async {
            rejected = uid;
          },
        ),
      ),
    );

    expect(find.text('Pending approvals'), findsOneWidget);
    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.textContaining('95301023'), findsOneWidget);
    expect(find.textContaining('CSE'), findsOneWidget);
    expect(find.textContaining('Directory match'), findsOneWidget);
    expect(find.text('Approve'), findsOneWidget);
    expect(find.text('Reject'), findsOneWidget);

    await tester.tap(find.text('Approve'));
    await tester.pump();
    expect(approved, 'u1');

    await tester.tap(find.text('Reject'));
    await tester.pump();
    expect(rejected, 'u1');
  });

  testWidgets('empty queue explains that no one is waiting', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const PendingApprovalsScreen(requests: []),
      ),
    );

    expect(find.textContaining('No pending requests'), findsOneWidget);
  });
}
