import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/screens/member_form_screen.dart';
import 'package:prarobdho95/theme/app_theme.dart';

void main() {
  testWidgets('member form has Hall Information with hall name and room', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MemberFormScreen(
          userData: {
            'displayName': 'Test Member',
            'studentId': '950101',
            'hallName': 'Titumir Hall',
            'hallRoom': '201',
          },
        ),
      ),
    );

    expect(find.text('Hall Information'), findsOneWidget);
    expect(find.text('Hall Name'), findsOneWidget);
    expect(find.text('Room'), findsOneWidget);
    expect(find.text('Titumir Hall'), findsOneWidget);
    expect(find.text('201'), findsOneWidget);
  });
}
