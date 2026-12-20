import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/admin_tool.dart';
import 'package:prarobdho95/models/user_role.dart';
import 'package:prarobdho95/screens/admin_screen.dart';
import 'package:prarobdho95/theme/app_theme.dart';
import 'package:prarobdho95/utils/directory_export.dart';

Future<void> _pump(
  WidgetTester tester, {
  required UserRole role,
  required bool useWebInbox,
  ValueChanged<AdminTool>? onOpenTool,
  Future<void> Function(DirectoryExportFormat format)? onExportDirectory,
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
        onExportDirectory: onExportDirectory,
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
    expect(find.text('Export Directory'), findsOneWidget);
  });

  testWidgets('phone groupAdmin has no Export Directory button', (tester) async {
    await _pump(tester, role: UserRole.groupAdmin, useWebInbox: false);

    expect(find.text('Export Directory'), findsNothing);
    expect(find.text('Import CSV'), findsNothing);
  });

  testWidgets('web admin inbox shows Export Directory chip', (tester) async {
    await _pump(tester, role: UserRole.admin, useWebInbox: true);

    expect(
      find.byKey(Key('admin-chip-${AdminTool.exportDirectory.name}')),
      findsOneWidget,
    );
    expect(find.text('Export Directory'), findsOneWidget);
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

  testWidgets('Export Directory chip then CSV reports csv', (tester) async {
    DirectoryExportFormat? exported;
    await _pump(
      tester,
      role: UserRole.admin,
      useWebInbox: true,
      onExportDirectory: (format) async => exported = format,
    );

    await tester.tap(
      find.byKey(Key('admin-chip-${AdminTool.exportDirectory.name}')),
    );
    await tester.pump();
    expect(find.text('Download directory'), findsOneWidget);
    await tester.tap(find.byKey(const Key('export-directory-csv')));
    await tester.pump();
    expect(exported, DirectoryExportFormat.csv);
  });
}
