import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/directory_columns.dart';
import 'package:prarobdho95/widgets/directory_web_table.dart';

void main() {
  testWidgets('web directory table shows requested columns and member values', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectoryWebTable(
            users: [
              (
                id: 'u1',
                data: {
                  'studentId': '950101',
                  'displayName': 'Nayeem Ahmad',
                  'department': 'CSE',
                  'nickName': 'Nayeem',
                  'email': 'nayeem@example.com',
                  'phoneNumber': '+8801711000000',
                  'country': 'Canada',
                  'currentDistrict': 'Toronto',
                  'homeDistrict': 'Dhaka',
                },
              ),
            ],
            visibleColumnIds: DirectoryColumns.defaultVisibleIds,
            selectedUserId: null,
            horizontalController: controller,
            onView: (_, __) {},
            onEdit: (_, __) {},
          ),
        ),
      ),
    );

    for (final label in [
      'ID',
      'Name',
      'Dept',
      'Nickname',
      'Email',
      'Mobile',
      'Current Country',
      'Current District',
      'Home District',
    ]) {
      expect(find.text(label), findsOneWidget);
    }

    expect(find.text('950101'), findsOneWidget);
    expect(find.text('Nayeem Ahmad'), findsOneWidget);
    expect(find.text('CSE'), findsOneWidget);
    expect(find.text('Canada'), findsOneWidget);
    expect(find.text('Toronto'), findsOneWidget);
    expect(find.text('Dhaka'), findsOneWidget);
  });

  testWidgets('hidden columns are omitted from the table', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectoryWebTable(
            users: const [
              (
                id: 'u1',
                data: {
                  'displayName': 'Nayeem Ahmad',
                  'email': 'nayeem@example.com',
                },
              ),
            ],
            visibleColumnIds: {'name', 'email'},
            selectedUserId: null,
            horizontalController: controller,
            onView: (_, __) {},
            onEdit: (_, __) {},
          ),
        ),
      ),
    );

    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Dept'), findsNothing);
    expect(find.text('Current Country'), findsNothing);
  });

  testWidgets('column picker lists every directory column', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectoryColumnPickerButton(
            visibleColumnIds: DirectoryColumns.defaultVisibleIds,
            onToggle: (_) {},
            onShowAll: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Columns'));
    await tester.pumpAndSettle();

    expect(find.text('Visible columns'), findsOneWidget);
    expect(find.text('Dept'), findsOneWidget);
    expect(find.text('Current Country'), findsOneWidget);
    expect(find.text('Home District'), findsOneWidget);
    expect(find.text('Show all'), findsNothing);
  });

  testWidgets('column picker hides a column from the table', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var visible = DirectoryColumns.defaultVisibleIds;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                children: [
                  DirectoryColumnPickerButton(
                    visibleColumnIds: visible,
                    onToggle: (id) {
                      setState(() {
                        visible = DirectoryColumns.toggle(visible, id);
                      });
                    },
                    onShowAll: () {
                      setState(() {
                        visible = DirectoryColumns.defaultVisibleIds;
                      });
                    },
                  ),
                  Expanded(
                    child: DirectoryWebTable(
                      users: const [
                        (
                          id: 'u1',
                          data: {
                            'displayName': 'Nayeem Ahmad',
                            'department': 'CSE',
                          },
                        ),
                      ],
                      visibleColumnIds: visible,
                      selectedUserId: null,
                      horizontalController: controller,
                      onView: (_, __) {},
                      onEdit: (_, __) {},
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('Dept'), findsWidgets);

    await tester.tap(find.byTooltip('Columns'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Dept'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Columns'));
    await tester.pumpAndSettle();

    expect(find.text('Dept'), findsNothing);
    expect(find.text('CSE'), findsNothing);
    expect(find.text('Nayeem Ahmad'), findsOneWidget);
  });
}
