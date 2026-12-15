# Home + Updates merge Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (native, this session). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One Home page with CMS on top and the full post feed below; Updates is no longer a tab.

**Architecture:** `HomeNav` / `AppPaths` drop the Updates destination and send `/updates` to `/`. `HomeSectionsView` exposes slivers (greeting, sections, optional feed heading). `UpdatesScreen` prepends those slivers on one `CustomScrollView`. `CommunityHomeScreen` hosts that composed feed. Create Post appears on Home and reloads the Home feed.

**Tech Stack:** Flutter, existing Firestore Home CMS and posts.

**Spec:** `docs/superpowers/specs/2026-12-15-home-updates-merge-design.md`

## Global Constraints

- Do not bump `VERSION` / `pubspec.yaml`.
- Feedback stays a web rail tab and a mobile profile-menu item.
- Create Post remains groupAdmin+.
- One scroll view; empty feed must not hide CMS.
- Heading copy is exactly `Latest from the batch`.

## Review Focus

- `/updates` bookmark signed-in lands on Home with CMS + feed.
- Member mobile bar is only Home and Directory.
- Admin web Create Post is visible on Home and missing on Directory/Feedback/Admin.
- Empty posts still show welcome/event cards and the feed heading.
- After creating a post, Home feed reloads without navigating to a removed Updates tab.

---

### Task 1: Nav and paths

**Files:**
- Modify: `lib/utils/home_nav.dart`, `lib/utils/app_paths.dart`
- Test: `test/home_nav_test.dart`, `test/app_paths_test.dart`

**Interfaces:**
- Produces: `webTabs` / `mobileTabs` without `HomeNavTab.updates`; `showCreatePostOnWeb` true only for Home when `canPost`; `AppPaths.resolveSignedIn('/updates')` → `AppPaths.home`; `homeTabFor('/updates')` → `HomeNavTab.home`; `pathForHomeTab(HomeNavTab.updates)` → `AppPaths.home`.

- [ ] **Step 1: Write the failing tests** in `test/home_nav_test.dart` and `test/app_paths_test.dart` for the Interfaces values.
- [ ] **Step 2: Run** `flutter test test/home_nav_test.dart test/app_paths_test.dart` — Expected: FAIL on tab lists / `/updates` resolve.
- [ ] **Step 3: Implement** nav lists, `showCreatePostOnWeb` on Home, and path aliases.
- [ ] **Step 4: Re-run** the same tests — Expected: PASS.

### Task 2: Home section slivers and feed heading

**Files:**
- Modify: `lib/widgets/home_sections.dart`
- Test: `test/home_sections_test.dart`

**Interfaces:**
- Produces: `HomeSectionsView.feedHeading` = `'Latest from the batch'`; `HomeSectionsView.slivers(BuildContext context)` returns CMS slivers plus the heading when `feedHeading` is set; existing greeting/section tests still pass.

- [ ] **Step 1: Write a failing test** that a `HomeSectionsView` with `feedHeading: HomeSectionsView.feedHeading` shows `Latest from the batch`.
- [ ] **Step 2: Run** `flutter test test/home_sections_test.dart` — Expected: FAIL (no heading).
- [ ] **Step 3: Implement** `feedHeading` field, `slivers(context)`, and `build` via `CustomScrollView`.
- [ ] **Step 4: Re-run** — Expected: PASS, including the existing golden.

### Task 3: Feed scroll accepts leading slivers

**Files:**
- Modify: `lib/screens/updates_screen.dart`

**Interfaces:**
- Consumes: leading slivers from Task 2.
- Produces: `UpdatesScreen({Key? key, List<Widget> leadingSlivers = const []})`; one `CustomScrollView` that always starts with `leadingSlivers`; initial load and empty states keep those slivers; scaffold background `AppTheme.primaryLighter`.

- [ ] **Step 1: Implement** the constructor and unified scroll (no isolated widget test: `UpdatesScreen` boots Firebase). Empty copy stays `No updates yet` / `Be the first to share an update!` without a 0.3-screen spacer.
- [ ] **Step 2: Run** `flutter test test/desktop_post_card_test.dart` — Expected: PASS.

### Task 4: Wire Home

**Files:**
- Modify: `lib/screens/community_home_screen.dart`, `lib/screens/home_screen.dart`

**Interfaces:**
- Consumes: Tasks 1–3.
- Produces: Home tab is `CommunityHomeScreen(updatesKey: _updatesKey)` which builds `UpdatesScreen` with CMS + `HomeSectionsView.feedHeading` slivers; `/updates` tab case also serves that screen; create-post success goes to `AppPaths.home` and `reload()`; no full-page spinner that hides fallback CMS.

- [ ] **Step 1: Implement** the wiring.
- [ ] **Step 2: Run** `flutter test` — Expected: all pass.
