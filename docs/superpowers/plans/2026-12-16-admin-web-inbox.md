# Web Admin Inbox Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (native, this session). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Web Admin lands on pending approvals and open feedback you can finish on the page; other tools are chips that open existing screens.

**Architecture:** Pure `AdminTool.chipsFor(role)` plus a presentational `AdminWebInbox` fed with lists and callbacks. `AdminScreen` chooses the inbox when `useWebLayout` (injectable for tests), streams live data otherwise, and keeps the square grid on phone.

**Tech Stack:** Flutter widget tests, existing `MembershipService` / `FeedbackService`, `AppNavigator.go`.

**Spec:** `docs/superpowers/specs/2026-12-16-admin-web-inbox-design.md`

## Global Constraints

- Do not bump `VERSION` / `pubspec.yaml`.
- Do not commit unless asked.
- Web inbox only when `ResponsiveUtils.useWebLayout` (or injected `useWebInbox`).
- Mobile Admin Panel stays the square grid and Details dump.
- Approvals and Done are admin/superAdmin; groupAdmin sees Members chip only.
- Import CSV and Clear Data are superAdmin only.
- Feedback rail tab stays; Admin shows open items only.

## Review Focus

- Widget tests run with `kIsWeb == false`; inbox must be injectable or tests always see the phone grid.
- Tapping Done on a feedback row must not also open Feedback.
- Empty approvals and empty feedback still show both columns and the chips.
- groupAdmin web inbox has no Approve, no Done, no approval column.
- Phone Admin still shows Members square and Details when `useWebInbox: false`.

---

### Task 1: Chip list by role

**Files:**
- Create: `lib/models/admin_tool.dart`
- Test: `test/admin_tool_test.dart`

**Interfaces:**
- Produces: `enum AdminTool { members, home, notices, memories, notifications, settings, importCsv, clearData }` with `String get label` (`Members`, `Home`, `Notices`, `Memories`, `Notifications`, `Settings`, `Import CSV`, `Clear Data`) and `static List<AdminTool> chipsFor(UserRole role)`. member → `[]`; groupAdmin → `[members]`; admin → `[members, home, notices, memories, notifications, settings]`; superAdmin → admin list plus `importCsv`, `clearData`.

- [ ] **Step 1: Write the failing test** `test/admin_tool_test.dart` — member empty; groupAdmin only Members; admin six tools in that order; superAdmin eight, last is Clear Data.
- [ ] **Step 2: Run** `flutter test test/admin_tool_test.dart` — Expected: FAIL (missing library).
- [ ] **Step 3: Implement** `AdminTool` in `lib/models/admin_tool.dart`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 2: AdminWebInbox widget

**Files:**
- Create: `lib/widgets/admin_web_inbox.dart`
- Test: `test/admin_web_inbox_test.dart`

**Interfaces:**
- Consumes: `AdminTool.chipsFor`, `JoinRequest`, `FeedbackItem`.
- Produces: `AdminWebInbox({required UserRole role, String? group, required List<JoinRequest> pendingRequests, required List<FeedbackItem> openFeedback, required Future<void> Function(String uid) onApprove, required Future<void> Function(String uid) onReject, required Future<void> Function(String id) onMarkDone, required ValueChanged<AdminTool> onOpenTool, ValueChanged<String>? onOpenFeedback})`. Keys: `admin-web-inbox`, `admin-chip-{tool.name}`, `admin-approvals-column`, `admin-feedback-column`, `admin-approve-{uid}`, `admin-reject-{uid}`, `admin-feedback-done-{id}`, `admin-feedback-row-{id}`. Copy: `Pending approvals`, `Open feedback`, `No pending requests`, `No open feedback`, `Approve`, `Reject`, `Done`, `Directory match`. Filter `openFeedback` to `isOpen`. Hide both columns when `role == UserRole.groupAdmin`. Clear Data chip uses a danger style.

- [ ] **Step 1: Write failing widget tests** — superAdmin sees chips including Clear Data, pending name/id/dept/email/Directory match, Approve/Reject call through; open feedback text/type/votes/author, Done calls through; row tap opens feedback id; Done tap does not open feedback; empty lists show empty copy and still show chips; groupAdmin has Members chip, no columns, no Approve/Done; done items in `openFeedback` are omitted.
- [ ] **Step 2: Run** `flutter test test/admin_web_inbox_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** `AdminWebInbox`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 3: Wire AdminScreen

**Files:**
- Modify: `lib/screens/admin_screen.dart`
- Test: `test/admin_screen_test.dart`

**Interfaces:**
- Consumes: `AdminWebInbox`, `MembershipService.watchPendingRequests`, `FeedbackService.watchAll`, `AppNavigator.go(AppPaths.feedback)`.
- Produces: `AdminScreen({UserRole? role, String? group, List<JoinRequest>? pendingRequests, List<FeedbackItem>? openFeedback, bool? useWebInbox, Future<void> Function(String uid)? onApprove, Future<void> Function(String uid, {String? reason})? onReject, Future<void> Function(String id)? onMarkDone, ValueChanged<AdminTool>? onOpenTool, ValueChanged<String>? onOpenFeedback})`. `useWebInbox ?? ResponsiveUtils.useWebLayout(context)`. Web: no AppBar, inbox body, default chip navigation to existing screens, default feedback row → `AppNavigator.go(AppPaths.feedback)` (or `onOpenFeedback`). Phone (`useWebInbox: false`): existing square grid and Details. Injected role skips `RoleService`; injected lists skip Firestore streams.

- [ ] **Step 1: Write failing tests** — `useWebInbox: true` + injected admin: no `Admin Actions` / Details / back AppBar, has `Pending approvals`; `useWebInbox: false` + injected admin: has `Admin Actions` and `Manage All Members`; chip Members with `onOpenTool` fires `AdminTool.members`.
- [ ] **Step 2: Run** `flutter test test/admin_screen_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** injection and layout branch on `AdminScreen`.
- [ ] **Step 4: Run** `flutter test test/admin_tool_test.dart test/admin_web_inbox_test.dart test/admin_screen_test.dart` then `flutter test` — Expected: PASS. Do not bump version. Do not commit.
