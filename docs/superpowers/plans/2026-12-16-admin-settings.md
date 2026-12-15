# Admin Settings Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (native, this session). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Admins toggle calling and member posting, and tune Home column widths, from a Settings screen that applies live.

**Architecture:** `AppSettings` lives at `siteContent/settings`. Pure helpers clamp values and pick feed columns. `HomeNav` takes `membersCanPost`. Firestore rules read the same doc. Admin Settings screen writes it; Home, Directory, and calling listen.

**Tech Stack:** Flutter, Firestore `siteContent`, existing `firestore.rules` tests.

**Spec:** `docs/superpowers/specs/2026-12-16-admin-settings-design.md`

## Global Constraints

- Do not bump `VERSION` / `pubspec.yaml`.
- Do not commit unless asked.
- Settings is admin/superAdmin only (not groupAdmin).
- Missing settings doc equals today’s behavior: calling on, members cannot post, side 320, second column at 1400, max 2 columns.
- UI is not the only gate for posting or calling.

## Review Focus

- Member create post still fails when `membersCanPost` is missing or false.
- groupAdmin can still create a post when `membersCanPost` is false.
- Call create fails when `callingEnabled` is false; succeeds when the doc is missing.
- `maxFeedColumns` 1 never yields 2 even at 1800px.
- Member with `membersCanPost` true gets mobile Post tab and web Create Post, and still has no Admin tab.

---

### Task 1: AppSettings model and column helper

**Files:**
- Create: `lib/models/app_settings.dart`
- Modify: `lib/utils/home_feed_layout.dart`
- Modify: `lib/widgets/home_two_pane.dart`
- Test: `test/app_settings_test.dart`
- Test: `test/home_feed_layout_test.dart`

**Interfaces:**
- Produces: `AppSettings` with `callingEnabled`, `membersCanPost`, `sideColumnWidth`, `twoColumnMinWindowWidth`, `maxFeedColumns`, `threeColumnMinWindowWidth`. `AppSettings.defaults` and `AppSettings.fromMap(Map?)` clamp side 240–480, max columns 1–3, breakpoints ≥ 900, `threeColumnMinWindowWidth >= twoColumnMinWindowWidth`. `toMap()`. `HomeFeedLayout.feedColumnsForWindow(double width, {AppSettings settings = AppSettings.defaults})` uses those fields. `HomeTwoPane({required Widget feed, required Widget side, double sideWidth = HomeFeedLayout.sideColumnWidth})`.

- [ ] **Step 1: Write failing tests** — empty map equals defaults (calling true, membersCanPost false, 320 / 1400 / 2 / 1800); `membersCanPost: true` and `callingEnabled: false` round-trip; side 100 clamps to 240, 900 to 480; max 0→1, 9→3; columns at 1399/1400/1800 for max 1, 2, 3.
- [ ] **Step 2: Run** `flutter test test/app_settings_test.dart test/home_feed_layout_test.dart` — Expected: FAIL (missing model).
- [ ] **Step 3: Implement** model, helper, optional `sideWidth` on `HomeTwoPane`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 2: HomeNav membersCanPost

**Files:**
- Modify: `lib/utils/home_nav.dart`
- Test: `test/home_nav_test.dart`

**Interfaces:**
- Produces: `HomeNav({required bool hasAdminAccess, this.membersCanPost = false})`; `canPost => hasAdminAccess || membersCanPost`; mobile Post tab when `canPost`; web tabs unchanged (no Admin for members).

- [ ] **Step 1: Write failing tests** — `HomeNav(hasAdminAccess: false, membersCanPost: true)`: `canPost` true, mobile tabs include Post, `showCreatePostOnWeb(0)` true, web tabs have no Admin. Existing member/admin tests still pass with default `membersCanPost: false`.
- [ ] **Step 2: Run** `flutter test test/home_nav_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** the constructor and getters.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 3: Firestore rules

**Files:**
- Modify: `firestore.rules`
- Test: `test/firestore.rules.test.mjs`

**Interfaces:**
- Consumes: `siteContent/settings` fields `membersCanPost`, `callingEnabled`.
- Produces: posts create if `isGroupAdmin()` or (`isApproved()` and `membersCanPost == true`); calls create also requires calling enabled (missing doc or missing field = enabled).

- [ ] **Step 1: Add tests** — member create fails with no settings doc; succeeds when `membersCanPost: true`; groupAdmin create succeeds when `membersCanPost: false`; call create succeeds with no settings doc; fails when `callingEnabled: false`.
- [ ] **Step 2: Implement** rules helpers and update post/call create.
- [ ] **Step 3: Run** `firebase emulators:exec --only firestore "/opt/homebrew/bin/node --test test/firestore.rules.test.mjs"` — Expected: PASS.

### Task 4: Settings screen

**Files:**
- Create: `lib/widgets/app_settings_form.dart`
- Test: `test/app_settings_form_test.dart`

**Interfaces:**
- Consumes: `AppSettings`.
- Produces: `AppSettingsForm({required AppSettings settings, required ValueChanged<AppSettings> onSave})` with keys `settings-calling`, `settings-members-can-post`, `settings-side-width`, `settings-two-column-min`, `settings-max-columns`, `settings-three-column-min` (three-column field only if max is 3), Save key `settings-save`. Copy: **Voice & video calling**, **Members can create posts**, **Side width**, **Second column from**, **Max post columns**, **Third column from**.

- [ ] **Step 1: Write failing widget tests** for switches, fields, save payload, and hiding the third-column field when max is 2.
- [ ] **Step 2: Run** `flutter test test/app_settings_form_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** the form.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 5: Wire service, Admin, Home, calling, feed

**Files:**
- Create: `lib/services/app_settings_service.dart`
- Create: `lib/screens/app_settings_screen.dart`
- Modify: `lib/screens/admin_screen.dart`, `home_screen.dart`, `community_home_screen.dart`, `updates_screen.dart`, `directory_screen.dart`, `user_detail_screen.dart`, `calling_service.dart`
- Modify: `lib/widgets/call_listener.dart`, `directory_web_table.dart`
- Test: `test/directory_web_table_test.dart` (hide call icons when `callingEnabled: false`)

**Interfaces:**
- Consumes: Tasks 1–4.
- Produces: `AppSettingsService.watch()` / `load()` / `save()` on `siteContent/settings`. Admin tile **Settings**. HomeScreen `HomeNav(hasAdminAccess, membersCanPost: settings.membersCanPost)`. Feed columns and `HomeTwoPane.sideWidth` from settings. Call buttons hidden when calling off; `startCall` no-ops; incoming listener does not present a ring.

- [ ] **Step 1: Implement** wiring. `DirectoryWebTable.callingEnabled` defaults true.
- [ ] **Step 2: Run** `flutter test` — Expected: all pass.
