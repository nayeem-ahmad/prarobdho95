# Directory Sort and Widths Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Web Directory table sorts by clicking column headers and remembers those sorts plus dragged column widths on this device.

**Architecture:** Keep sort and width logic in `DirectoryColumns` / `DirectoryColumnPrefs`. `DirectoryScreen` owns the current sort and stored widths, sorts the filtered list, and passes them into `DirectoryWebTable`. The table renders pixel widths, clickable headers, and drag handles.

**Tech Stack:** Flutter, existing `shared_preferences` via `DirectoryColumnPrefs`.

**Spec:** `docs/superpowers/specs/2026-12-15-directory-sort-widths-design.md`

## Global Constraints

- Web table only for headers and resize; `_filterAndSortUsers` may apply the remembered sort to mobile order as well.
- Actions column is not sortable and not resizable; width stays `176`.
- Empty cell display `-` always sorts last, including when descending.
- First click on a new column sorts ascending; same column toggles direction.
- Default sort: column `id`, ascending.
- Do not shrink a column below its `minWidth`.
- Visibility key `directory_visible_columns` is unchanged.
- Do not bump `VERSION` / `pubspec.yaml`.

## Review Focus

- Empty values stay last when sorting descending.
- A stored width for a hidden column is ignored in layout and restored when the column is shown again.
- Dragging cannot go below `minWidth`.
- Unknown stored sort column falls back to `id` ascending.
- Existing column-visibility tests still pass with default sort/width params.

## File structure

- Modify: `lib/utils/directory_columns.dart`
- Modify: `lib/widgets/directory_web_table.dart`
- Modify: `lib/screens/directory_screen.dart`
- Test: `test/directory_columns_test.dart`
- Test: `test/directory_web_table_test.dart`

---

### Task 1: Sort and width helpers + prefs

**Files:**
- Modify: `lib/utils/directory_columns.dart`
- Test: `test/directory_columns_test.dart`

**Interfaces:**
- Consumes: `DirectoryColumns.valueFor`, `DirectoryColumn.minWidth` / `flex`, existing `DirectoryColumnPrefs.load` / `save`
- Produces:
  - `static int compareRows(Map<String, dynamic> a, Map<String, dynamic> b, String columnId, bool ascending)`
  - `static ({String columnId, bool ascending}) nextSort(String currentColumnId, bool currentAscending, String tappedColumnId)`
  - `static Map<String, double> widthsFromStored(List<String>? entries)` — entries `'id:168'`; unknown ids and invalid numbers dropped
  - `static List<String> widthsToStored(Map<String, double> widths)` — known ids only, `'id:168.0'` style via `width.toString()`
  - `static Map<String, double> layoutWidths({required List<DirectoryColumn> columns, required Map<String, double> stored, required double viewportWidth, double actionWidth = 176, double horizontalPadding = 32})`
  - `DirectoryColumnPrefs.widthsKey = 'directory_column_widths'`
  - `DirectoryColumnPrefs.sortColumnKey = 'directory_sort_column'`
  - `DirectoryColumnPrefs.sortAscendingKey = 'directory_sort_ascending'`
  - `static Future<Map<String, double>> loadWidths()`
  - `static Future<void> saveWidths(Map<String, double> widths)`
  - `static Future<({String columnId, bool ascending})> loadSort()` — unknown/missing → `(columnId: 'id', ascending: true)`
  - `static Future<void> saveSort(String columnId, bool ascending)`

- [x] **Step 1: Write the failing tests** in `test/directory_columns_test.dart`

```dart
test('compareRows sorts text case-insensitively and keeps empty last', () {
  final a = {'displayName': 'nayeem'};
  final b = {'displayName': 'Ahmad'};
  final empty = <String, dynamic>{};
  expect(DirectoryColumns.compareRows(a, b, 'name', true), lessThan(0));
  expect(DirectoryColumns.compareRows(a, b, 'name', false), greaterThan(0));
  expect(DirectoryColumns.compareRows(empty, b, 'name', true), greaterThan(0));
  expect(DirectoryColumns.compareRows(empty, b, 'name', false), greaterThan(0));
});

test('nextSort starts ascending on a new column and toggles the same column', () {
  expect(DirectoryColumns.nextSort('id', true, 'name'), (columnId: 'name', ascending: true));
  expect(DirectoryColumns.nextSort('name', true, 'name'), (columnId: 'name', ascending: false));
});

test('layoutWidths uses minWidth plus flex share until a width is stored', () {
  final name = DirectoryColumns.all.firstWhere((c) => c.id == 'name');
  final dept = DirectoryColumns.all.firstWhere((c) => c.id == 'dept');
  final layout = DirectoryColumns.layoutWidths(
    columns: [name, dept],
    stored: const {},
    viewportWidth: 508 + 200,
  );
  expect(layout['name'], name.minWidth + 200 * (name.flex / (name.flex + dept.flex)));
  expect(layout['dept'], dept.minWidth + 200 * (dept.flex / (name.flex + dept.flex)));
});

test('layoutWidths keeps a stored width and clamps to minWidth', () {
  final name = DirectoryColumns.all.firstWhere((c) => c.id == 'name');
  final dept = DirectoryColumns.all.firstWhere((c) => c.id == 'dept');
  final layout = DirectoryColumns.layoutWidths(
    columns: [name, dept],
    stored: {'name': 240, 'dept': 10},
    viewportWidth: 200,
  );
  expect(layout['name'], 240);
  expect(layout['dept'], dept.minWidth);
});

test('column widths and sort are remembered in local prefs', () async {
  SharedPreferences.setMockInitialValues({});
  expect(await DirectoryColumnPrefs.loadWidths(), isEmpty);
  expect(await DirectoryColumnPrefs.loadSort(), (columnId: 'id', ascending: true));

  await DirectoryColumnPrefs.saveWidths({'name': 240, 'nope': 99});
  expect(await DirectoryColumnPrefs.loadWidths(), {'name': 240});

  await DirectoryColumnPrefs.saveSort('email', false);
  expect(await DirectoryColumnPrefs.loadSort(), (columnId: 'email', ascending: false));

  SharedPreferences.setMockInitialValues({
    DirectoryColumnPrefs.sortColumnKey: 'nope',
  });
  expect(await DirectoryColumnPrefs.loadSort(), (columnId: 'id', ascending: true));
});
```

- [x] **Step 2: Run tests to verify they fail**

Run: `flutter test test/directory_columns_test.dart`
Expected: FAIL — `compareRows` / `nextSort` / `layoutWidths` / new prefs APIs not defined

- [x] **Step 3: Implement the signatures in `lib/utils/directory_columns.dart`**

`compareRows` uses `valueFor`; `'-'` is empty. `layoutWidths`: stored ids become custom (clamped to `minWidth`); remaining columns get `minWidth` plus leftover `max(viewport, sumCustom + sumFlexMin + actionWidth + padding) - that min` split by `flex`; last flex column takes remainder. Hidden/unknown stored ids are omitted from the returned map.

- [x] **Step 4: Run tests to verify they pass**

Run: `flutter test test/directory_columns_test.dart`
Expected: PASS

---

### Task 2: Sortable, resizable web table

**Files:**
- Modify: `lib/widgets/directory_web_table.dart`
- Test: `test/directory_web_table_test.dart`

**Interfaces:**
- Consumes: Task 1 `layoutWidths`, `nextSort` is used by the screen in Task 3
- Produces: `DirectoryWebTable` optional `sortColumnId = 'id'`, `sortAscending = true`, `columnWidths = const {}`, `ValueChanged<String>? onSort`, `void Function(String id, double width)? onColumnResize`. Each data column is a `SizedBox` keyed `directory-col-{id}` with width from `layoutWidths`. Header tap calls `onSort(id)`. A drag handle keyed `directory-resize-{id}` on the right edge calls `onColumnResize(id, currentLayoutWidth + delta.dx)`. Active header shows `Icons.arrow_upward` or `Icons.arrow_downward` (size 14). Actions stays 176, no handle.

- [x] **Step 1: Write the failing tests** in `test/directory_web_table_test.dart`

```dart
testWidgets('tapping a column header reports that column for sorting', (tester) async {
  String? sorted;
  // pump DirectoryWebTable with two users, visibleColumnIds {'name', 'dept'}
  // onSort: (id) => sorted = id
  await tester.tap(find.text('Name'));
  expect(sorted, 'name');
});

testWidgets('active sort column shows a downward arrow when descending', (tester) async {
  // pump with sortColumnId: 'name', sortAscending: false
  expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
  expect(find.byIcon(Icons.arrow_upward), findsNothing);
});

testWidgets('dragging a column resize handle reports a new width', (tester) async {
  double? width;
  await tester.binding.setSurfaceSize(const Size(1200, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  // pump with visibleColumnIds {'name'}, onColumnResize: (id, w) { if (id == 'name') width = w; }
  await tester.drag(find.byKey(const Key('directory-resize-name')), const Offset(40, 0));
  expect(width, isNotNull);
  expect(width! > DirectoryColumns.all.firstWhere((c) => c.id == 'name').minWidth, isTrue);
});
```

Keep existing table tests compiling with the new optional params.

- [x] **Step 2: Run the new tests to verify they fail**

Run: `flutter test test/directory_web_table_test.dart`
Expected: FAIL — no `onSort` / resize keys / sort icons yet

- [x] **Step 3: Implement header tap, sort icon, pixel columns, and resize handles in `lib/widgets/directory_web_table.dart`**

Replace `Expanded(flex:)` data columns with `SizedBox(width: layout[id])`. Compute layout from `DirectoryColumns.layoutWidths` inside the existing `LayoutBuilder`.

- [x] **Step 4: Run table tests to verify they pass**

Run: `flutter test test/directory_web_table_test.dart`
Expected: PASS

---

### Task 3: Wire DirectoryScreen

**Files:**
- Modify: `lib/screens/directory_screen.dart`

**Interfaces:**
- Consumes: Task 1 prefs + `compareRows` / `nextSort`; Task 2 table callbacks
- Produces: `DirectoryScreen` loads widths and sort with visible columns in `initState`. `_filterAndSortUsers` sorts with `DirectoryColumns.compareRows`. Header `onSort` applies `nextSort` and `saveSort`. `onColumnResize` updates `_columnWidths` and `saveWidths`.

- [x] **Step 1: Write a failing unit-level assertion via existing helpers**

No new screen widget test (Firestore). After Task 1 helpers exist, change `_filterAndSortUsers` sort block from studentId-only to `compareRows` using `_sortColumnId` / `_sortAscending`. If those fields are missing the analyzer fails — that is the red before adding state.

- [x] **Step 2: Add `_columnWidths`, `_sortColumnId`, `_sortAscending`, load/save, and pass them into `DirectoryWebTable`**

Load in the existing `_loadVisibleColumns` (rename locally to load all table prefs if that is cleaner). Default `_sortColumnId = 'id'`, `_sortAscending = true`, `_columnWidths = {}`.

- [x] **Step 3: Run directory tests**

Run: `flutter test test/directory_columns_test.dart test/directory_web_table_test.dart`
Expected: PASS

- [x] **Step 4: Run the full suite**

Run: `flutter test`
Expected: PASS (all tests)

---
