# Shareable screen URLs Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every durable web screen has a copyable `https://prarobdho95.org/…` path that opens that screen after sign-in.

**Architecture:** Add `AppLocation.parse` for the path table. `AppRouterDelegate` still owns overlays (profile, insights, compose, album, photo, admin tools, existing post/notifications). `HomeScreen` keeps tab-owned children (member, conversation, feedback item) in sync with the path. `AppNavigator.go` pushes history; `replace` is for access redirects and photo swipes.

**Tech Stack:** Flutter path URL strategy, existing `AppRouterDelegate` / `HomeScreen.path`, clipboard + `share_plus` via `AppLinks`.

**Spec:** `docs/superpowers/specs/2026-12-21-shareable-screen-urls-design.md`

## Global Constraints

- Canonical origin `https://prarobdho95.org`.
- Do not bump VERSION / pubspec version in the feature commit.
- Do not add packages.
- Signed-out visitors keep the path and sign in first.
- No App Links, no Open Graph per screen, no directory filter query strings.
- Missing/forbidden copy is the spec snackbar, then the parent path.

## Review Focus

- Browser Back from a member, album, photo, or admin tool opens the parent path with the inner screen closed.
- Photo swipe replaces the URL; Back from a photo returns to the album, not the previous photo.
- A member visiting `/admin/settings` lands on Home, not Settings.
- A groupAdmin visiting `/admin/settings` lands on `/admin`, and `/admin/members` stays.
- `/messages/{id}` for a conversation the visitor is not in opens the inbox with the spec snackbar.

---

### Task 1: AppLocation and AppPaths

**Files:**
- Create: `lib/utils/app_route.dart`
- Modify: `lib/utils/app_paths.dart`
- Test: `test/app_paths_test.dart`

**Interfaces:**
- Produces:
  - `enum AppOverlay { none, notifications, profile, insights, compose, post, album, albumMedia, adminTool }`
  - `class AppLocation` with `path`, `tab` (`HomeNavTab`), `overlay` (`AppOverlay`), `memberId`, `memberEdit`, `conversationId`, `albumId`, `mediaId`, `feedbackId`, `postId`, `adminSegment` (`String?`), `keepsHomeTab`
  - `AppLocation.parse(String path)` after `AppPaths.normalize`
  - `AppLocation.resolveSignedIn({required bool hasAdminAccess, bool isAdmin = false, bool isSuperAdmin = false, bool messagingEnabled = true, bool canPost = false})` → `AppLocation` (aliases and access redirects)
  - `AppPaths` builders: `member(String id, {bool edit = false})`, `conversation(String id)`, `album(String id)`, `albumMedia(String albumId, String mediaId)`, `feedbackItem(String id)`, `adminMembers`, `adminMemberNew`, `adminMember(String id)`, `adminApprovals`, `adminHome`, `adminNotices`, `adminAlbums`, `adminNotifications`, `adminSettings`, `adminImport`, `adminClear`, `profile`, `insights`, `compose`
  - Id extractors: `memberIdFrom`, `conversationIdFrom`, `albumIdFrom`, `mediaIdFrom`, `feedbackIdFrom` (null when that segment is absent)
  - `AppPaths.resolveSignedIn` stays; add the new named args with defaults; return `location.path`

`adminSegment` values: `members`, `members/new`, `members/{id}`, `approvals`, `home`, `notices`, `albums`, `notifications`, `settings`, `import`, `clear`.

`tab` for `/directory/{id}` is Directory; for `/messages/{id}` Messages; for `/albums/{id}` Albums; for `/admin/…` Admin; for `/posts/{id}` and `/compose` Home; for `/profile` `/notifications` `/insights` the overlay does not change `tab` (`keepsHomeTab: true`; `tab` defaults to Home when parsed in isolation).

- [ ] **Step 1: Write the failing tests** in `test/app_paths_test.dart`

```dart
test('member path round-trips', () {
  expect(AppPaths.member('abc'), '/directory/abc');
  expect(AppPaths.member('a/b', edit: true), '/directory/a%2Fb/edit');
  expect(AppLocation.parse('/directory/abc').memberId, 'abc');
  expect(AppLocation.parse('/directory/a%2Fb/edit').memberEdit, isTrue);
});

test('album media path round-trips', () {
  expect(AppPaths.albumMedia('g1', 'm1'), '/albums/g1/media/m1');
  final loc = AppLocation.parse('/albums/g1/media/m1');
  expect(loc.albumId, 'g1');
  expect(loc.mediaId, 'm1');
  expect(loc.overlay, AppOverlay.albumMedia);
});

test('admin aliases resolve', () {
  expect(
    AppPaths.resolveSignedIn('/admin-import', hasAdminAccess: true, isSuperAdmin: true),
    '/admin/import',
  );
  expect(
    AppPaths.resolveSignedIn('/clear-data', hasAdminAccess: true, isSuperAdmin: true),
    '/admin/clear',
  );
});

test('access redirects', () {
  expect(AppPaths.resolveSignedIn('/admin/settings', hasAdminAccess: false), '/');
  expect(
    AppPaths.resolveSignedIn('/admin/settings', hasAdminAccess: true, isAdmin: false),
    '/admin',
  );
  expect(
    AppPaths.resolveSignedIn('/admin/members', hasAdminAccess: true, isAdmin: false),
    '/admin/members',
  );
  expect(
    AppPaths.resolveSignedIn('/messages/batch', hasAdminAccess: false, messagingEnabled: false),
    '/',
  );
  expect(
    AppPaths.resolveSignedIn('/compose', hasAdminAccess: false, canPost: false),
    '/',
  );
  expect(
    AppPaths.resolveSignedIn('/insights', hasAdminAccess: false),
    '/directory',
  );
});
```

Also keep every existing `app_paths_test` assertion green (`/updates` → `/`, `/memories` → `/albums`, posts, notifications).

- [ ] **Step 2: Run `flutter test test/app_paths_test.dart` and confirm the new tests fail**
- [ ] **Step 3: Implement `AppLocation` and the `AppPaths` builders / `resolveSignedIn` extras**
- [ ] **Step 4: Run `flutter test test/app_paths_test.dart` and confirm they pass**
- [ ] **Step 5: Commit** `feat: Parse shareable paths for every durable screen.`

---

### Task 2: AppLinks

**Files:**
- Create: `lib/utils/app_links.dart`
- Modify: `lib/utils/post_links.dart`
- Test: `test/app_links_test.dart`, `test/post_links_test.dart`

**Interfaces:**
- Consumes: `AppPaths` paths
- Produces: `AppLinks.origin` (`https://prarobdho95.org`), `AppLinks.url(String path)`, `AppLinks.copyOrShare(BuildContext context, String path)` (web clipboard + snackbar `Link copied`; native `SharePlus.instance.share`)
- `PostLinks.origin` / `shareUrl` / `copyOrShare` delegate to `AppLinks`

- [ ] **Step 1: Write failing tests**

```dart
test('url prefixes the canonical origin', () {
  expect(AppLinks.url('/directory/abc'), 'https://prarobdho95.org/directory/abc');
});
```

Keep `PostLinks.shareUrl('abc123') == 'https://prarobdho95.org/posts/abc123'`.

- [ ] **Step 2: Run `flutter test test/app_links_test.dart test/post_links_test.dart` and confirm fail/pass cycle**
- [ ] **Step 3: Implement `AppLinks`; thin-wrap `PostLinks`**
- [ ] **Step 4: Commit** `feat: Share any app path from one helper.`

---

### Task 3: Router go/replace and overlay stack

**Files:**
- Modify: `lib/app_navigator.dart`, `lib/app_router.dart`
- Test: `test/app_paths_test.dart` already covers parse; add `test/app_router_paths_test.dart` only if a pure helper is extracted. Otherwise verify overlays in later widget tests. Extract `List<Page<void>> pagesFor(AppLocation loc, {required String homeTabPath})` if it keeps `build` readable.

**Interfaces:**
- Consumes: `AppLocation.parse`, `AppLocation.resolveSignedIn`
- Produces:
  - `AppNavigator.go(String path)` push
  - `AppNavigator.replace(String path)` replace
  - `AppRouterDelegate.go(String path, {bool replace = false})`
  - `currentConfiguration` is the full path
  - Home page `path:` is the tab path (`loc.keepsHomeTab` ? `_homePath` : path with overlay stripped to the tab+child ids). Overlay-stripped examples: `/albums/g1/media/m1` → HomeScreen path `/albums`; `/admin/members` → `/admin`; `/directory/u1` → `/directory/u1`; `/profile` → previous `_homePath`
  - Stack overlays for `AppOverlay` in this order under Home: admin tool, album, albumMedia, post, notifications, profile, insights, compose
  - `onDidRemovePage` goes to the parent path (photo → album, album → `/albums`, admin tool → `/admin`, post → `/`, profile/notifications/insights/compose → `_homePath`)
  - Access resolve uses `replace: true`

Admin overlay widgets (existing screens): `ManageMembersScreen`, `MemberFormScreen`, `PendingApprovalsScreen`, `EditHomeScreen`, `ManageNoticesScreen`, `ManageGalleriesScreen`, `ComposeNotificationScreen`, `AppSettingsScreen`, `AdminImportScreen`, `ClearDataScreen`.

Album overlay: a `GalleryDetailPage` (mirror `PostDetailPage`) that loads `GalleryService.getGallery`. Photo overlay: `MediaViewerScreen` after loading `GalleryService.streamGalleryMedia` once (or a small `AlbumMediaPage`).

- [ ] **Step 1: Add `AppNavigator.replace` and a replace flag on `go`**
- [ ] **Step 2: Parse `_path` in `build` and stack the spec overlays**
- [ ] **Step 3: Parent-path pop in `onDidRemovePage`**
- [ ] **Step 4: Run `flutter test test/app_paths_test.dart`**
- [ ] **Step 5: Commit** `feat: Stack shareable overlays on the app router.`

---

### Task 4: Directory member URLs

**Files:**
- Modify: `lib/screens/directory_screen.dart`, `lib/screens/home_screen.dart`, `lib/screens/community_home_screen.dart`, `lib/screens/updates_screen.dart`, `lib/screens/user_detail_screen.dart`
- Test: `test/directory_web_table_test.dart` stays; add selection-callback coverage in a new `test/directory_screen_path_test.dart` **or** extend an injected-data test if one exists. Prefer a focused widget test that pumps `DirectoryScreen` is hard (Firestore). Instead test a small helper `DirectoryPaths` is unnecessary — test HomeScreen path wiring via `AppLocation` and test `UserDetailScreen` Share. For Directory, add optional `selectedUserId` / `onSelectionChanged` and a unit-free widget test only if Directory can be pumped with injected users. If not, cover classmate tap → `AppNavigator.go` in `test/home_classmates_card_test.dart` or the existing card test by stubbing `goPath`.

**Interfaces:**
- Consumes: `AppPaths.member`, `AppLinks.copyOrShare`
- Produces: `DirectoryScreen({String? selectedUserId, bool selectedUserEdit = false, ValueChanged<String?>? onSelectionChanged})`
  - Selecting a row calls `onSelectionChanged(id)` (edit: caller passes `/edit` via HomeScreen)
  - Close calls `onSelectionChanged(null)`
  - When `selectedUserId` is set, web pane shows that member; phone pushes `UserDetailScreen` only when `onSelectionChanged` is null (mobile-without-router fallback)
- `HomeScreen._screenFor(Directory)` passes `memberIdFrom(path)` and `_go(id == null ? AppPaths.directory : AppPaths.member(id, edit: edit))`
- Classmate / author taps call `AppNavigator.go(AppPaths.member(uid))` instead of `Navigator.push`
- `UserDetailScreen` overflow or app-bar Share calls `AppLinks.copyOrShare(context, AppPaths.member(userId))`
- Missing member: snackbar spec copy, `onSelectionChanged(null)` / `_go(AppPaths.directory)` with replace

- [ ] **Step 1: Write a failing test that classmate tap reports `/directory/{id}` through `AppNavigator.goPath`**
- [ ] **Step 2: Implement Directory path props and replace member `Navigator.push` call sites that have a router**
- [ ] **Step 3: Add Share on `UserDetailScreen`**
- [ ] **Step 4: Run the touched tests plus `flutter test test/home_classmates_card_test.dart test/app_paths_test.dart`**
- [ ] **Step 5: Commit** `feat: Give each member profile a directory URL.`

---

### Task 5: Messages conversation URLs

**Files:**
- Modify: `lib/screens/messages_screen.dart`, `lib/screens/home_screen.dart`, `lib/utils/messaging_launch.dart`
- Test: `test/messages_screen_test.dart`

**Interfaces:**
- Consumes: `AppPaths.conversation`, `AppPaths.messages`
- Produces: `MessagesScreen.onConversationChanged` `ValueChanged<String?>?` — `_open` reports the id; inbox-only (phone back) reports null
- `HomeScreen` passes `initialConversationId: AppPaths.conversationIdFrom(path)` and `_go(id == null ? AppPaths.messages : AppPaths.conversation(id))`
- `MessagingLaunch.open(id)` also `AppNavigator.go(AppPaths.conversation(id))`
- Forbidden/missing conversation: snackbar spec copy, go `/messages` replace

- [ ] **Step 1: Write failing test** that tapping `messages-row-a_b` calls `onConversationChanged('a_b')`
- [ ] **Step 2: Run `flutter test test/messages_screen_test.dart` and confirm it fails**
- [ ] **Step 3: Implement the callback and HomeScreen / MessagingLaunch wiring**
- [ ] **Step 4: Run the test and confirm it passes**
- [ ] **Step 5: Commit** `feat: Give each conversation a messages URL.`

---

### Task 6: Albums and photo URLs

**Files:**
- Modify: `lib/screens/albums_screen.dart`, `lib/screens/gallery_detail_screen.dart`, `lib/screens/media_viewer_screen.dart`, `lib/app_router.dart`
- Test: `test/albums_screen_test.dart`, `test/gallery_detail_screen_test.dart`

**Interfaces:**
- Consumes: `AppPaths.album`, `AppPaths.albumMedia`, `GalleryService.getGallery`, `GalleryService.streamGalleryMedia`
- Produces: `AlbumsScreen.onOpenGallery` `ValueChanged<String>?` — card tap reports `gallery.id` instead of `Navigator.push` when set
- `GalleryDetailScreen.onOpenMedia` `void Function(String mediaId)?` — thumbnail reports media id when set
- `MediaViewerScreen.onPageChanged` `ValueChanged<String>?` — swipe reports current media id
- Router: album overlay loads gallery; unpublished + non-admin → snackbar + `/albums` replace; photo overlay loads media list, `initialIndex` from id; swipe `AppNavigator.replace(AppPaths.albumMedia(albumId, mediaId))`
- Share on album and photo via `AppLinks.copyOrShare`

- [ ] **Step 1: Write failing tests** that album card tap calls `onOpenGallery('g1')` and a thumbnail can call `onOpenMedia`
- [ ] **Step 2: Implement callbacks, router album/media pages, missing-resource snackbars**
- [ ] **Step 3: Run `flutter test test/albums_screen_test.dart test/gallery_detail_screen_test.dart`**
- [ ] **Step 4: Commit** `feat: Give albums and photos shareable URLs.`

---

### Task 7: Feedback item URLs

**Files:**
- Modify: `lib/screens/feedback_screen.dart`, `lib/screens/home_screen.dart`, `lib/screens/admin_screen.dart`
- Test: `test/feedback_screen_test.dart`

**Interfaces:**
- Consumes: `AppPaths.feedbackItem`, `AppPaths.feedback`
- Produces: `FeedbackScreen({String? highlightedId, ValueChanged<String?>? onHighlightChanged})` — tapping a card reports its id; missing id snackbar + parent
- Admin inbox `onOpenFeedback` goes `AppPaths.feedbackItem(id)` instead of `/feedback`
- HomeScreen passes `feedbackIdFrom(path)`

- [ ] **Step 1: Write failing test** that tapping a feedback card with `onHighlightChanged` reports that id
- [ ] **Step 2: Implement highlight + path wiring**
- [ ] **Step 3: Run `flutter test test/feedback_screen_test.dart test/admin_web_inbox_test.dart`**
- [ ] **Step 4: Commit** `feat: Give each feedback item a URL.`

---

### Task 8: Profile, Insights, Compose

**Files:**
- Modify: `lib/screens/home_screen.dart`, `lib/app_router.dart`
- Test: `test/home_nav_test.dart` (path helpers already in Task 1). Add a widget test only if HomeScreen can be pumped without Firebase; otherwise rely on `AppLocation` + a test that `_openNotifications`-style path methods would use `AppPaths.profile` / `insights` / `compose`. Prefer extracting `void openProfile()` on HomeScreen to call `_go(AppPaths.profile)` and unit-test via `onPathChanged` if HomeScreen is too heavy — then just switch the existing `Navigator.push` to `_go` when `_pathDriven`.

**Interfaces:**
- My Profile menu → `_go(AppPaths.profile)` when path-driven
- Insights menu → `_go(AppPaths.insights)` when path-driven
- Create post (web dialog and mobile tab) → `_go(AppPaths.compose)` when path-driven; router overlay shows `CreatePostScreen`; success replace `/`
- `keepsHomeTab` so the rail stays on the previous tab

- [ ] **Step 1: Switch the three `Navigator.push` / dialog entry points to `_go` when `_pathDriven`**
- [ ] **Step 2: Stack the three overlays in the router (Task 3 may already have the pages)**
- [ ] **Step 3: Run `flutter test test/home_nav_test.dart test/app_paths_test.dart`**
- [ ] **Step 4: Commit** `feat: Route profile, insights, and compose through paths.`

---

### Task 9: Admin tool URLs

**Files:**
- Modify: `lib/screens/admin_screen.dart`, `lib/screens/home_screen.dart`, `lib/app_router.dart`, `lib/models/admin_tool.dart` (optional `path` helper)
- Test: `test/admin_screen_test.dart`, `test/admin_tool_test.dart`

**Interfaces:**
- Consumes: `AppPaths.admin*` builders
- Produces: default `_openTool` uses `AppNavigator.go` for every tool except export (dialog). Approvals square goes `/admin/members` no — `/admin/approvals`. Import/clear use `/admin/import` and `/admin/clear` (stop `pushNamed('/admin-import')`).
- `HomeScreen` may pass `onOpenTool: (tool) => _go(pathFor(tool))` so tests that inject `onOpenTool` stay valid
- Member form: Manage Members add/edit goes `/admin/members/new` or `/admin/members/{id}` when path-driven
- `groupAdmin` chips still only Members; URL resolve already bounces other tools

- [ ] **Step 1: Write failing test** that Import CSV on phone superAdmin reports a path go if you inject `onOpenTool` — keep existing `onOpenTool` tests; add `AdminTool` → path map test:

```dart
expect(AppPaths.pathForAdminTool(AdminTool.members), '/admin/members');
expect(AppPaths.pathForAdminTool(AdminTool.settings), '/admin/settings');
expect(AppPaths.pathForAdminTool(AdminTool.importCsv), '/admin/import');
```

- [ ] **Step 2: Implement `pathForAdminTool` and wire `_openTool` / approvals / member form**
- [ ] **Step 3: Run `flutter test test/admin_screen_test.dart test/admin_tool_test.dart test/app_paths_test.dart`**
- [ ] **Step 4: Commit** `feat: Give admin tools shareable URLs.`

---

### Task 10: Web Copy link

**Files:**
- Modify: `lib/screens/home_screen.dart`
- Test: prefer a small widget around the header action if HomeScreen cannot be pumped; otherwise key `copy-link` and test a extracted `CopyLinkButton({required String path})`

**Interfaces:**
- Produces: `CopyLinkButton` in `lib/widgets/copy_link_button.dart` with `Key('copy-link')`, tooltip `Copy link`, icon `Icons.link`, onPressed `AppLinks.copyOrShare(context, path)`
- Place it in the web header next to the notifications bell. Skip on mobile chrome (Share lives on content screens).

- [ ] **Step 1: Write failing widget test** that tapping `copy-link` is present on the button widget
- [ ] **Step 2: Implement the button and put it on the web header**
- [ ] **Step 3: Run its test**
- [ ] **Step 4: Commit** `feat: Add Copy link to the web header.`

---

### Task 11: Full suite

**Files:** none new unless a test failed

- [ ] **Step 1: Run `flutter test`**
- [ ] **Step 2: Parse CR-split logs for `All tests passed!`**
- [ ] **Step 3: Fix any regression from overlay `onDidRemovePage` or `HomeScreen` path resolve (use `replace` for `resolveSignedIn` mismatches in `_checkAdminAccess`)**
- [ ] **Step 4: Do not bump VERSION. Do not commit APKs or `test/failures`.**

---

## Self-review

- Spec table paths each have a builder in Task 1 and a wire-up task (4–9). Copy link is Task 10. History go/replace is Task 3. Missing copy is in Tasks 4–7 and router album pages.
- Export, calls, auth, comments, edit-post, debug, filter query strings have no tasks (non-goals).
- `AppNavigator.replace` is defined in Task 3 and used for swipes (Task 6) and access redirects (Tasks 1, 3, 11).
- `onOpenTool` injection on `AdminScreen` stays, so existing admin tests keep passing.
