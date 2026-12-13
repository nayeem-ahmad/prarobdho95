import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/constants/alumni_identity.dart';
import 'package:prarobdho95/screens/signin_screen.dart';
import 'package:prarobdho95/theme/app_theme.dart';

void main() {
  testWidgets('sign-in shows alumni identity and Google button', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const SignInScreen(),
      ),
    );

    expect(find.text(AlumniIdentity.name), findsOneWidget);
    expect(find.text(AlumniIdentity.affiliation), findsOneWidget);
    expect(find.text(AlumniIdentity.loginLine), findsOneWidget);
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });
}
