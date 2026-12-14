import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/screens/membership_registration_screen.dart';
import 'package:prarobdho95/screens/pending_approval_screen.dart';
import 'package:prarobdho95/theme/app_theme.dart';

void main() {
  testWidgets('registration asks for student ID, name, and department', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MembershipRegistrationScreen(
          initialName: 'Nayeem Ahmad',
          onSubmit: ({
            required studentId,
            required displayName,
            required department,
          }) async {},
          onSignOut: () {},
        ),
      ),
    );

    expect(find.text('Join Prarobdho 95'), findsOneWidget);
    expect(find.text('Student ID'), findsOneWidget);
    expect(find.text('7 digits, starting with 95'), findsOneWidget);
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Department'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
    expect(find.text('Nayeem Ahmad'), findsOneWidget);
    expect(find.text('Submit for approval'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('registration submit is blocked until the form is complete', (tester) async {
    var submitted = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MembershipRegistrationScreen(
          onSubmit: ({
            required studentId,
            required displayName,
            required department,
          }) async {
            submitted = true;
          },
          onSignOut: () {},
        ),
      ),
    );

    await tester.tap(find.text('Submit for approval'));
    await tester.pump();

    expect(submitted, isFalse);
    expect(find.text('Enter your student ID'), findsOneWidget);
  });

  testWidgets('pending approval shows submitted details and sign out', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: PendingApprovalScreen(
          displayName: 'Nayeem Ahmad',
          studentId: '95301023',
          department: 'CSE',
          onSignOut: () {},
        ),
      ),
    );

    expect(find.text('Waiting for approval'), findsOneWidget);
    expect(find.textContaining('95301023'), findsOneWidget);
    expect(find.textContaining('Nayeem Ahmad'), findsOneWidget);
    expect(find.textContaining('CSE'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });
}
