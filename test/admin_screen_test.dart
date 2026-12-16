import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/admin_tool.dart';
import 'package:prarobdho95/models/user_role.dart';
import 'package:prarobdho95/screens/admin_screen.dart';
import 'package:prarobdho95/theme/app_theme.dart';

Future<void> _pump(
  WidgetTester tester, {
  required UserRole role,
  required bool useWebInbox,
  ValueChanged<AdminTool>? onOpenTool,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: AdminScreen(
        role: role,
        pendingRequests: const [],
        openFeedback: const [],
        useWebInbox: useWebInbox,
        onOpenTool: onOpenTool,
      ),
    ),
  );
}

void main() {
  testWidgets('web inbox hides the square grid and nested back bar',
      (tester) async {
    await _pump(tester, role: UserRole.admin, useWebInbox: true);

    expect(find.text('Pending approvals'), findsOneWidget);
    expect(find.text('Open feedback'), findsOneWidget);
    expect(find.text('Admin Actions'), findsNothing);
    expect(find.text('Details'), findsNothing);
    expect(find.text('Manage All Members'), findsNothing);
    expect(find.byTooltip('Back'), findsNothing);
  });

  testWidgets('phone Admin keeps the square grid and Details', (tester) async {
    await _pump(tester, role: UserRole.admin, useWebInbox: false);

    expect(find.text('Admin Actions'), findsOneWidget);
    expect(find.text('Manage All Members'), findsOneWidget);
  });

  testWidgets('Members chip reports AdminTool.members', (tester) async {
    AdminTool? opened;
    await _pump(
      tester,
      role: UserRole.admin,
      useWebInbox: true,
      onOpenTool: (tool) => opened = tool,
    );

    await tester.tap(find.byKey(Key('admin-chip-${AdminTool.members.name}')));
    await tester.pump();
    expect(opened, AdminTool.members);
  });
}
