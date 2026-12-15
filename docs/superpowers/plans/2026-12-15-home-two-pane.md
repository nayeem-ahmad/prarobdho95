# Web Home two-pane Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (native, this session). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Facebook-style web Home with a feed column and a CMS + classmates side, two post columns when the window is 1400px or wider.

**Architecture:** Pure helpers pick feed column count and classmates. Small widgets render the two-pane shell, composer, and classmates card. `CommunityHomeScreen` stacks on mobile and splits on desktop. `UpdatesScreen` masonry uses at most two columns from `HomeFeedLayout.feedColumnsForWindow`.

**Tech Stack:** Flutter, existing Firestore Home CMS, `users` collection, `UpdatesScreen` masonry.

**Spec:** `docs/superpowers/specs/2026-12-15-home-two-pane-design.md`

## Global Constraints

- Do not bump `VERSION` / `pubspec.yaml`.
- Do not commit unless asked.
- Feedback stays a rail tab.
- Create Post / composer remain groupAdmin+.
- Empty feed must not hide CMS.
- Heading copy `Latest from the batch` on the mobile stack.
- Birthdays are out of scope.

## Review Focus

- Web width 900–1399 keeps one post column beside the 320px side.
- Web width 1400+ uses two masonry columns, never three.
- Pending/rejected members do not appear in classmates.
- See all routes to Directory; classmate tap opens that member.
- Mobile Home stays a single stacked scroll with CMS still visible when the feed is empty.

---

### Task 1: Feed column helper and two-pane shell

**Files:**
- Create: `lib/utils/home_feed_layout.dart`
- Create: `lib/widgets/home_two_pane.dart`
- Test: `test/home_feed_layout_test.dart`

**Interfaces:**
- Produces: `HomeFeedLayout.sideColumnWidth` = `320`; `HomeFeedLayout.twoColumnMinWindowWidth` = `1400`; `HomeFeedLayout.feedColumnsForWindow(double width)` → `2` if `width >= 1400` else `1`. `HomeTwoPane({required Widget feed, required Widget side})` is a `Row` of `Expanded(feed)` plus a `320`-wide side.

- [ ] **Step 1: Write the failing tests** for column counts at 899, 900, 1399, 1400, 1800 and for a 320-wide side in `HomeTwoPane`.
- [ ] **Step 2: Run** `flutter test test/home_feed_layout_test.dart` — Expected: FAIL (library missing).
- [ ] **Step 3: Implement** `HomeFeedLayout` and `HomeTwoPane`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 2: Classmate picker

**Files:**
- Create: `lib/utils/home_classmates.dart`
- Test: `test/home_classmates_test.dart`

**Interfaces:**
- Produces: `Classmate({required String id, required Map<String, dynamic> data})` with `displayName`, `photoUrl`, `studentId`, `subtitle`. `classmateSubtitle(Map<String, dynamic> data)` joins `ProfileConstants.departmentFrom` and `currentDistrict` (else `homeDistrict`) with ` · `. `pickClassmates(Iterable<MapEntry<String, Map<String, dynamic>>> users, {int limit = 8})` keeps `MembershipAccess.isVisibleInDirectory`, sorts by `studentId` then `displayName`, takes `limit`.

- [ ] **Step 1: Write failing tests** for subtitle, pending exclusion, sort, and limit 8.
- [ ] **Step 2: Run** `flutter test test/home_classmates_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** the helpers.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 3: Classmates card and composer

**Files:**
- Create: `lib/widgets/home_classmates_card.dart`
- Create: `lib/widgets/home_composer_bar.dart`
- Test: `test/home_classmates_card_test.dart`

**Interfaces:**
- Consumes: Task 2 `Classmate`.
- Produces: `HomeClassmatesCard({required List<Classmate> members, VoidCallback? onSeeAll, ValueChanged<Classmate>? onTap})` title `Classmates`, `See all` key `home-classmates-see-all`. `HomeComposerBar({required VoidCallback onTap})` hint `Share an update with the batch…`, key `home-composer`.

- [ ] **Step 1: Write failing widget tests** for names, See all, tap, and composer hint.
- [ ] **Step 2: Run** `flutter test test/home_classmates_card_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** the widgets.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 4: Feed uses window column helper

**Files:**
- Modify: `lib/screens/updates_screen.dart` (`_buildPostsView`)
- Test: `test/home_feed_layout_test.dart` (already covers the helper)

**Interfaces:**
- Consumes: `HomeFeedLayout.feedColumnsForWindow`.
- Produces: desktop masonry `columns:` is `feedColumnsForWindow(MediaQuery.size.width)` (1 or 2, never 3).

- [ ] **Step 1: Write a failing test** that `feedColumnsForWindow(1200)` is `1` (replaces the old 3-at-1200 rule).
- [ ] **Step 2: Confirm Task 1 tests still encode never-3 at 1800.
- [ ] **Step 3: Change** `_buildPostsView` to use the helper when `kIsWeb && width >= 900`.
- [ ] **Step 4: Run** `flutter test test/home_feed_layout_test.dart test/desktop_post_card_test.dart` — Expected: PASS.

### Task 5: Wire CommunityHomeScreen and HomeScreen

**Files:**
- Modify: `lib/screens/community_home_screen.dart`
- Modify: `lib/screens/home_screen.dart` (`_screenFor` Home case)

**Interfaces:**
- Consumes: Tasks 1–4.
- Produces: `CommunityHomeScreen({updatesKey, canPost = false, onCreatePost, onSeeAllDirectory})`. Desktop: `HomeTwoPane` feed = `UpdatesScreen` with composer sliver when `canPost`; side = CMS slivers (`heading: null`) + classmates stream (tap → `UserDetailScreen`, See all → `onSeeAllDirectory`). Mobile: current stacked CMS + `HomeSectionsView.feedHeading` + feed. `HomeScreen` passes `canPost: _nav.canPost`, `onCreatePost: _showCreatePostModal`, `onSeeAllDirectory: () => _go(AppPaths.directory)`.

- [ ] **Step 1: Implement** the wiring. Classmates stream `FirebaseService.firestore.collection('users')` through `pickClassmates`.
- [ ] **Step 2: Run** `flutter test` — Expected: all pass.
