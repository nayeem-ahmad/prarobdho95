import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/directory_columns.dart';
import 'package:prarobdho95/widgets/directory_web_table.dart';
import 'package:prarobdho95/widgets/presence_badge.dart';

void main() {
  testWidgets('web directory table shows requested columns and member values', (
    tester,
  ) async {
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
            onVoiceCall: (_, __) {},
            onVideoCall: (_, __) {},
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
    expect(find.byTooltip('Voice Call'), findsOneWidget);
  });

  testWidgets('hides call actions when calling is disabled', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectoryWebTable(
            users: const [
              (id: 'u1', data: {'displayName': 'Ada'}),
            ],
            visibleColumnIds: const {'name'},
            selectedUserId: null,
            horizontalController: controller,
            callingEnabled: false,
            onView: (_, __) {},
            onEdit: (_, __) {},
            onVoiceCall: (_, __) {},
            onVideoCall: (_, __) {},
          ),
        ),
      ),
    );

    expect(find.byTooltip('Voice Call'), findsNothing);
    expect(find.byTooltip('Video Call'), findsNothing);
    expect(find.byTooltip('View details'), findsOneWidget);
  });

  testWidgets('shows presence-dot for online member ids', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectoryWebTable(
            users: const [
              (id: 'u1', data: {'displayName': 'Ada', 'studentId': '950101'}),
              (
                id: 'csv_2',
                data: {
                  'displayName': 'Bea',
                  'studentId': '950102',
                  'mergedToUid': 'u2',
                },
              ),
            ],
            visibleColumnIds: const {'id'},
            selectedUserId: null,
            horizontalController: controller,
            onlineIds: {'u1'},
            onView: (_, __) {},
            onEdit: (_, __) {},
            onVoiceCall: (_, __) {},
            onVideoCall: (_, __) {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('presence-dot')), findsOneWidget);
  });

  testWidgets('shows Message when messaging is enabled', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectoryWebTable(
            users: const [
              (id: 'u1', data: {'displayName': 'Ada'}),
            ],
            visibleColumnIds: const {'name'},
            selectedUserId: null,
            horizontalController: controller,
            currentUserId: 'me',
            messagingEnabled: true,
            onView: (_, __) {},
            onEdit: (_, __) {},
            onVoiceCall: (_, __) {},
            onVideoCall: (_, __) {},
            onMessage: (_, __) {},
          ),
        ),
      ),
    );

    expect(find.byTooltip('Message'), findsOneWidget);
  });

  testWidgets('hides Message when messaging is disabled or self', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectoryWebTable(
            users: const [
              (id: 'me', data: {'displayName': 'Me'}),
            ],
            visibleColumnIds: const {'name'},
            selectedUserId: null,
            horizontalController: controller,
            currentUserId: 'me',
            messagingEnabled: false,
            onView: (_, __) {},
            onEdit: (_, __) {},
            onVoiceCall: (_, __) {},
            onVideoCall: (_, __) {},
            onMessage: (_, __) {},
          ),
        ),
      ),
    );

    expect(find.byTooltip('Message'), findsNothing);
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
            onVoiceCall: (_, __) {},
            onVideoCall: (_, __) {},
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
                      onVoiceCall: (_, __) {},
                      onVideoCall: (_, __) {},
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

  testWidgets('ID cell shows a profile avatar to the left of the student ID', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectoryWebTable(
            users: const [
              (
                id: 'u1',
                data: {'studentId': '950101', 'displayName': 'Nayeem Ahmad'},
              ),
            ],
            visibleColumnIds: const {'id'},
            selectedUserId: null,
            horizontalController: controller,
            onView: (_, __) {},
            onEdit: (_, __) {},
            onVoiceCall: (_, __) {},
            onVideoCall: (_, __) {},
          ),
        ),
      ),
    );

    expect(find.byType(CircleAvatar), findsOneWidget);
    expect(find.text('N'), findsOneWidget);
    expect(find.text('950101'), findsOneWidget);

    final row = tester.widget<Row>(
      find
          .ancestor(of: find.byType(CircleAvatar), matching: find.byType(Row))
          .first,
    );
    expect(row.children.first, isA<PresenceBadge>());
  });

  testWidgets(
    'Actions column has voice and video call buttons that invoke callbacks',
    (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      String? voiceId;
      String? videoId;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DirectoryWebTable(
              users: const [
                (
                  id: 'u1',
                  data: {'studentId': '950101', 'displayName': 'Nayeem Ahmad'},
                ),
              ],
              visibleColumnIds: const {'id'},
              selectedUserId: null,
              horizontalController: controller,
              onView: (_, __) {},
              onEdit: (_, __) {},
              onVoiceCall: (id, _) => voiceId = id,
              onVideoCall: (id, _) => videoId = id,
            ),
          ),
        ),
      );

      expect(find.byTooltip('Voice Call'), findsOneWidget);
      expect(find.byTooltip('Video Call'), findsOneWidget);
      expect(find.byTooltip('View details'), findsOneWidget);
      expect(find.byTooltip('Edit member'), findsNothing);

      await tester.tap(find.byTooltip('Voice Call'));
      await tester.tap(find.byTooltip('Video Call'));
      expect(voiceId, 'u1');
      expect(videoId, 'u1');
    },
  );

  testWidgets(
    'voice and video call buttons are omitted for the signed-in member',
    (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DirectoryWebTable(
              users: const [
                (
                  id: 'me',
                  data: {'studentId': '950101', 'displayName': 'Nayeem Ahmad'},
                ),
                (
                  id: 'other',
                  data: {'studentId': '950202', 'displayName': 'A Member'},
                ),
              ],
              visibleColumnIds: const {'id'},
              selectedUserId: null,
              currentUserId: 'me',
              horizontalController: controller,
              onView: (_, __) {},
              onEdit: (_, __) {},
              onVoiceCall: (_, __) {},
              onVideoCall: (_, __) {},
            ),
          ),
        ),
      );

      expect(find.byTooltip('Voice Call'), findsOneWidget);
      expect(find.byTooltip('Video Call'), findsOneWidget);
      expect(find.text('950101'), findsOneWidget);
      expect(find.text('950202'), findsOneWidget);
    },
  );

  testWidgets('tapping a column header reports that column for sorting', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    String? sorted;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectoryWebTable(
            users: const [
              (
                id: 'u1',
                data: {'displayName': 'Nayeem Ahmad', 'department': 'CSE'},
              ),
            ],
            visibleColumnIds: const {'name', 'dept'},
            selectedUserId: null,
            horizontalController: controller,
            onView: (_, __) {},
            onEdit: (_, __) {},
            onVoiceCall: (_, __) {},
            onVideoCall: (_, __) {},
            onSort: (id) => sorted = id,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Name'));
    expect(sorted, 'name');
  });

  testWidgets('active sort column shows a downward arrow when descending', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectoryWebTable(
            users: const [
              (id: 'u1', data: {'displayName': 'Nayeem Ahmad'}),
            ],
            visibleColumnIds: const {'name', 'dept'},
            selectedUserId: null,
            horizontalController: controller,
            sortColumnId: 'name',
            sortAscending: false,
            onView: (_, __) {},
            onEdit: (_, __) {},
            onVoiceCall: (_, __) {},
            onVideoCall: (_, __) {},
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
    expect(find.byIcon(Icons.arrow_upward), findsNothing);
  });

  testWidgets('dragging a column resize handle reports a new width', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var widths = <String, double>{};
    double? width;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return DirectoryWebTable(
                users: const [
                  (id: 'u1', data: {'displayName': 'Nayeem Ahmad'}),
                ],
                visibleColumnIds: const {'name'},
                selectedUserId: null,
                horizontalController: controller,
                columnWidths: widths,
                onView: (_, __) {},
                onEdit: (_, __) {},
                onVoiceCall: (_, __) {},
                onVideoCall: (_, __) {},
                onColumnResize: (id, next) {
                  setState(() {
                    widths = {...widths, id: next};
                    if (id == 'name') width = next;
                  });
                },
              );
            },
          ),
        ),
      ),
    );

    await tester.drag(
      find.byKey(const Key('directory-resize-name')),
      const Offset(40, 0),
    );
    await tester.pumpAndSettle();
    expect(width, isNotNull);
    expect(
      width! > DirectoryColumns.all.firstWhere((c) => c.id == 'name').minWidth,
      isTrue,
    );
  });

  testWidgets(
    'hides Edit member on other rows when viewer cannot edit others',
    (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DirectoryWebTable(
              users: const [
                (id: 'other', data: {'displayName': 'Ada'}),
              ],
              visibleColumnIds: const {'name'},
              selectedUserId: null,
              currentUserId: 'me',
              canEditOthers: false,
              horizontalController: controller,
              onView: (_, __) {},
              onEdit: (_, __) {},
              onVoiceCall: (_, __) {},
              onVideoCall: (_, __) {},
            ),
          ),
        ),
      );

      expect(find.byTooltip('View details'), findsOneWidget);
      expect(find.byTooltip('Edit member'), findsNothing);
    },
  );

  testWidgets('shows Edit member on the signed-in member row', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectoryWebTable(
            users: const [
              (id: 'me', data: {'displayName': 'Me'}),
            ],
            visibleColumnIds: const {'name'},
            selectedUserId: null,
            currentUserId: 'me',
            canEditOthers: false,
            horizontalController: controller,
            onView: (_, __) {},
            onEdit: (_, __) {},
            onVoiceCall: (_, __) {},
            onVideoCall: (_, __) {},
          ),
        ),
      ),
    );

    expect(find.byTooltip('Edit member'), findsOneWidget);
  });

  testWidgets('shows Edit member on other rows when viewer can edit others', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectoryWebTable(
            users: const [
              (id: 'other', data: {'displayName': 'Ada'}),
            ],
            visibleColumnIds: const {'name'},
            selectedUserId: null,
            currentUserId: 'me',
            canEditOthers: true,
            horizontalController: controller,
            onView: (_, __) {},
            onEdit: (_, __) {},
            onVoiceCall: (_, __) {},
            onVideoCall: (_, __) {},
          ),
        ),
      ),
    );

    expect(find.byTooltip('Edit member'), findsOneWidget);
  });

  testWidgets(
    'Actions column stays fully visible when the table is narrower than all columns',
    (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.binding.setSurfaceSize(const Size(1000, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DirectoryWebTable(
              users: const [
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
              currentUserId: 'me',
              canEditOthers: true,
              horizontalController: controller,
              onView: (_, __) {},
              onEdit: (_, __) {},
              onVoiceCall: (_, __) {},
              onVideoCall: (_, __) {},
              onMessage: (_, __) {},
            ),
          ),
        ),
      );

      final table = tester.getRect(find.byType(DirectoryWebTable));
      void expectFullyVisible(Finder finder) {
        final rect = tester.getRect(finder);
        expect(rect.left, greaterThanOrEqualTo(table.left - 0.5));
        expect(rect.right, lessThanOrEqualTo(table.right + 0.5));
      }

      expectFullyVisible(find.text('Actions'));
      expectFullyVisible(find.byTooltip('Voice Call'));
      expectFullyVisible(find.byTooltip('Video Call'));
      expectFullyVisible(find.byTooltip('Message'));
      expectFullyVisible(find.byTooltip('View details'));
      expectFullyVisible(find.byTooltip('Edit member'));
    },
  );
}
