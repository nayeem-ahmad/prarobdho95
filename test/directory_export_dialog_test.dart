import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/theme/app_theme.dart';
import 'package:prarobdho95/utils/directory_export.dart';
import 'package:prarobdho95/widgets/directory_export_dialog.dart';

void main() {
  testWidgets('CSV button returns csv', (tester) async {
    DirectoryExportFormat? chosen;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () async {
                  chosen = await showDirectoryExportDialog(context);
                },
                child: const Text('Open'),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    expect(find.text('Download directory'), findsOneWidget);
    await tester.tap(find.byKey(const Key('export-directory-csv')));
    await tester.pump();
    expect(chosen, DirectoryExportFormat.csv);
  });

  testWidgets('Excel button returns excel', (tester) async {
    DirectoryExportFormat? chosen;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () async {
                  chosen = await showDirectoryExportDialog(context);
                },
                child: const Text('Open'),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('export-directory-excel')));
    await tester.pump();
    expect(chosen, DirectoryExportFormat.excel);
  });

  testWidgets('Cancel leaves the format null', (tester) async {
    DirectoryExportFormat? chosen = DirectoryExportFormat.csv;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () async {
                  chosen = await showDirectoryExportDialog(context);
                },
                child: const Text('Open'),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(chosen, isNull);
  });
}
