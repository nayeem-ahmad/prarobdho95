# Directory Export Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (native, this session). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Admin and superAdmin download the approved directory as CSV or Excel.

**Architecture:** Pure `DirectoryExport` builds CSV (UTF-8 BOM) and SpreadsheetML `.xls` from member maps. Admin chip `exportDirectory` opens a format dialog, loads `users`, filters with `select`, then saves (web download / mobile share).

**Tech Stack:** Flutter, existing `csv` package, Firestore `users`, `file_picker` / `share_plus`.

**Spec:** `docs/superpowers/specs/2026-12-20-directory-export-design.md`

## Global Constraints

- Do not bump `VERSION` / `pubspec.yaml`.
- Do not commit unless asked.
- Export is admin/superAdmin only (not groupAdmin).
- Skip pending/rejected and rows with `mergedToUid`.
- No family fields. No new packages.

## Review Focus

- groupAdmin has no Export Directory chip or square button.
- Pending member is omitted; approved with empty approvalStatus is included.
- Merged CSV row (`mergedToUid` set) is omitted; the Google uid row is kept.
- CSV quotes a name that contains a comma.
- Excel XML escapes `<` and `&` in a name.

---

### Task 1: DirectoryExport builder

**Files:**
- Create: `lib/utils/directory_export.dart`
- Test: `test/directory_export_test.dart`

**Interfaces:**
- Produces: `enum DirectoryExportFormat { csv, excel }`
- `DirectoryExport.headers` — 24 labels from the spec, in order.
- `DirectoryExport.include(Map<String, dynamic> data) -> bool`
- `DirectoryExport.select(Iterable<Map<String, dynamic>> docs) -> List<Map<String, dynamic>>` (include + sort studentId then name, blank id last)
- `DirectoryExport.row(Map<String, dynamic> data) -> List<String>`
- `DirectoryExport.toCsv(List<Map<String, dynamic>> members) -> String` (BOM + rfc rows)
- `DirectoryExport.toExcel(List<Map<String, dynamic>> members) -> String` (SpreadsheetML)
- `DirectoryExport.filename(DirectoryExportFormat format, DateTime now) -> String`
- `DirectoryExport.build(members, format, {required DateTime now}) -> ({String filename, Uint8List bytes, String mimeType})`

- [ ] **Step 1: Write failing tests** in `test/directory_export_test.dart`: headers length 24 starting Student ID ending Approval Status; include approved and missing approvalStatus, exclude pending/rejected and mergedToUid; select sorts 9502001 before 9501002 after 9501001 and blank id last; row maps department/hall/country helpers; CSV starts with BOM, quotes `Ahmad, Nayeem`, filename `prarobdho95-directory-2026-12-20.csv`; Excel filename `.xls`, escapes `&` and `<`, mime `application/vnd.ms-excel`.
- [ ] **Step 2: Run** `flutter test test/directory_export_test.dart` — Expected: FAIL (missing library).
- [ ] **Step 3: Implement** `lib/utils/directory_export.dart`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 2: AdminTool chip

**Files:**
- Modify: `lib/models/admin_tool.dart`
- Modify: `test/admin_tool_test.dart`
- Modify: `test/admin_web_inbox_test.dart`
- Modify: `test/admin_screen_test.dart`

**Interfaces:**
- Produces: `AdminTool.exportDirectory` label `Export Directory`. `_adminChips` after settings. superAdmin: exportDirectory then importCsv then clearData. groupAdmin still only Members.

- [ ] **Step 1: Write failing tests** — admin chips include Export Directory after Settings; superAdmin length 9 with export before import; groupAdmin has no export; web inbox finds `admin-chip-exportDirectory`; phone Admin grid shows Export Directory for admin and hides it for groupAdmin.
- [ ] **Step 2: Run** `flutter test test/admin_tool_test.dart test/admin_web_inbox_test.dart test/admin_screen_test.dart` — Expected: FAIL.
- [ ] **Step 3: Add enum value, label, chipsFor, mobile square button.**
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 3: Format dialog, save, AdminScreen export

**Files:**
- Create: `lib/widgets/directory_export_dialog.dart`
- Create: `lib/utils/directory_file_saver.dart`
- Modify: `lib/screens/admin_screen.dart`
- Test: `test/directory_export_dialog_test.dart`
- Modify: `test/admin_screen_test.dart`

**Interfaces:**
- Produces: `DirectoryExportDialog` keys `export-directory-csv`, `export-directory-excel`; `showDirectoryExportDialog(BuildContext) -> Future<DirectoryExportFormat?>`. `DirectoryFileSaver.save({filename, bytes, mimeType})`. Admin `_openTool(exportDirectory)` shows the dialog, loads `users`, `select`s, `build`s, saves, snackbar `Exported N members`. Injected `onOpenTool` still intercepts chips. `onExportDirectory` optional for tests.

- [ ] **Step 1: Write failing tests** — dialog CSV/Excel/cancel; AdminScreen with `onExportDirectory` records format after tapping chip then CSV (web inbox).
- [ ] **Step 2: Run** `flutter test test/directory_export_dialog_test.dart test/admin_screen_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement dialog, saver, AdminScreen switch + mobile onTap.**
- [ ] **Step 4: Re-run** — Expected: PASS.
- [ ] **Step 5: Run** `flutter test` — Expected: All tests passed.
