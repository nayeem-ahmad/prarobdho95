# Admin Post Date/Time Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Admins can set `createdAt` on any Updates post so past times backdate the feed and future times schedule the post until that time.

**Architecture:** Keep one field, `createdAt`. Member and group-admin feeds query `createdAt ≤ now`. Admins also load `createdAt > now` into a Scheduled block. Firestore rules hide future posts from non-admins. Tag notifications are skipped when `createdAt` is in the future.

**Tech Stack:** Flutter, Cloud Firestore, existing `RoleService.isAdmin()`, Material `showDatePicker` / `showTimePicker`.

**Spec:** `docs/superpowers/specs/2026-12-14-admin-post-datetime-design.md`

## Global Constraints

- Admin means `RoleService.isAdmin()` (`admin` and `superAdmin`). Group admins do not set dates and do not see Scheduled.
- One field: `createdAt`. No `publishedAt`, no `status`, no Cloud Function publisher.
- Date picker range: 1990 through `DateTime.now().year + 5`. Device local time stored as Firestore `Timestamp`.
- Helper copy: `Scheduled — this post will appear then.`
- Scheduled subtitle: `Goes live 20 Dec, 9:00 AM` (day, abbreviated month, 12-hour time).
- Scheduled section header: `SCHEDULED`
- Tag notifications only when `createdAt` is not in the future.
- Delete stays author-only.
- Do not wire `WhatsNewScreen` or `HomeDashboardScreen`.
- Do not bump `VERSION` / `pubspec.yaml`.

## Review Focus

- Member list query without `createdAt ≤ now` is denied by rules — pin in rules tests.
- Author update that changes `createdAt` is denied; author update of `text` still allowed — pin in rules tests.
- Group admin cannot create a post with future `createdAt`; admin can — pin in rules tests.
- `createPost` with a future `createdAt` does not send tag notifications — pin by extracting `PostService.shouldSendTagNotifications`.
- Setting a live post’s time into the future unpublishes it for members (read fails) — pin in rules tests.

## File structure

- Modify: `lib/models/post.dart`
- Modify: `lib/services/post_service.dart`
- Modify: `firestore.rules`
- Create: `lib/widgets/post_date_time_field.dart`
- Modify: `lib/screens/create_post_screen.dart`, `lib/screens/edit_post_screen.dart`, `lib/screens/updates_screen.dart`, `lib/screens/comments_screen.dart`
- Test: `test/post_test.dart`, `test/post_date_time_field_test.dart`, `test/firestore.rules.test.mjs`

---

### Task 1: Post date helpers

**Files:**
- Modify: `lib/models/post.dart`
- Test: `test/post_test.dart`

**Interfaces:**
- Consumes: existing `Post({createdAt, ...})`
- Produces:
  - `bool isScheduled([DateTime? now])` — `createdAt.isAfter(now ?? DateTime.now())`
  - `String get scheduledSubtitle` — `Goes live {d} {Mon}, {h}:{mm} {AM|PM}` with months `Jan`…`Dec`, hour 12-hour no leading zero, minutes two digits. Example: `createdAt = DateTime(2026, 12, 20, 9, 0)` → `'Goes live 20 Dec, 9:00 AM'`; `DateTime(2026, 12, 20, 21, 5)` → `'Goes live 20 Dec, 9:05 PM'`
  - `static DateTime combineDateAndTime(DateTime date, TimeOfDay time)` in `lib/widgets/post_date_time_field.dart` is Task 4; do not add Flutter `TimeOfDay` to the model.

- [ ] **Step 1: Write the failing test** in `test/post_test.dart`

```dart
Post postAt(DateTime createdAt) => Post(
  id: 'p1',
  authorUid: 'u1',
  authorName: 'A',
  text: 'Hello',
  createdAt: createdAt,
);

test('isScheduled is true only after now', () {
  final now = DateTime(2026, 12, 14, 12, 0);
  expect(postAt(DateTime(2026, 12, 14, 11, 59)).isScheduled(now), isFalse);
  expect(postAt(now).isScheduled(now), isFalse);
  expect(postAt(DateTime(2026, 12, 14, 12, 1)).isScheduled(now), isTrue);
});

test('scheduledSubtitle uses day month and 12-hour time', () {
  expect(
    postAt(DateTime(2026, 12, 20, 9, 0)).scheduledSubtitle,
    'Goes live 20 Dec, 9:00 AM',
  );
  expect(
    postAt(DateTime(2026, 12, 20, 21, 5)).scheduledSubtitle,
    'Goes live 20 Dec, 9:05 PM',
  );
  expect(
    postAt(DateTime(2026, 12, 20, 0, 0)).scheduledSubtitle,
    'Goes live 20 Dec, 12:00 AM',
  );
  expect(
    postAt(DateTime(2026, 12, 20, 12, 0)).scheduledSubtitle,
    'Goes live 20 Dec, 12:00 PM',
  );
});
```

- [ ] **Step 2: Run** `flutter test test/post_test.dart`  
  Expected: FAIL (missing `isScheduled` / `scheduledSubtitle`)

- [ ] **Step 3: Implement** `isScheduled` and `scheduledSubtitle` on `Post` in `lib/models/post.dart`.

- [ ] **Step 4: Run** `flutter test test/post_test.dart`  
  Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add test/post_test.dart lib/models/post.dart
git commit -m "Add post scheduled helpers for admin date/time."
```

---

### Task 2: Firestore rules for live vs scheduled posts

**Files:**
- Modify: `firestore.rules` (`match /posts/{postId}`)
- Test: `test/firestore.rules.test.mjs`

**Interfaces:**
- Consumes: existing `isAdmin()`, `isGroupAdmin()`, `samplePost(authorUid)`
- Produces: posts read/create/update as in the spec, with 2-minute slack on live reads/creates so client `now` vs `request.time` does not fail member queries:
  - `function isLivePost() { return resource.data.createdAt <= request.time + duration.value(2, 'm'); }`
  - `function willBeLive() { return request.resource.data.createdAt <= request.time + duration.value(2, 'm'); }`
  - read: `isAuthenticated() && (isLivePost() || isAdmin())`
  - create: `isGroupAdmin() && request.auth.uid == request.resource.data.authorUid && (willBeLive() || isAdmin())`
  - update: `isAuthenticated() && (isAdmin() || request.resource.data.diff(resource.data).affectedKeys().hasOnly(['likedBy']) || (request.auth.uid == resource.data.authorUid && request.resource.data.createdAt == resource.data.createdAt))`
  - delete unchanged (author only)

Add `function adminUserDb()` already exists as `adminDb()`. Seed `role: 'admin'` user `plainAdmin1` **or** reuse `admin1` (superadmin). Reuse `admin1` for isAdmin tests.

`samplePost(authorUid, createdAt = new Date())` so tests can pass a future `Date`.

- [ ] **Step 1: Add failing rules tests** to `test/firestore.rules.test.mjs`

```js
test('member cannot read a future post', async () => { /* seed createdAt: +1 day; assertFails member get; assertSucceeds admin get */ });
test('member can list live posts with createdAt filter', async () => { /* assertSucceeds where createdAt <= now orderBy createdAt */ });
test('member cannot list all posts without createdAt filter', async () => { /* seed a future post; assertFails collection get / orderBy createdAt */ });
test('author cannot change createdAt', async () => { /* seed own post as groupAdmin1; assertFails update createdAt; assertSucceeds update text */ });
test('group admin cannot create a future post', async () => { /* assertFails add samplePost(..., tomorrow) */ });
test('admin can create a future post and update createdAt', async () => { /* assertSucceeds add future; assertSucceeds update createdAt */ });
test('member cannot read a post moved into the future', async () => { /* admin updates createdAt to tomorrow; assertFails member get */ });
```

- [ ] **Step 2: Run** `firebase emulators:exec --only firestore "/opt/homebrew/bin/node --test test/firestore.rules.test.mjs"`  
  Expected: FAIL on the new tests (old tests still pass except member unfiltered list if any)

- [ ] **Step 3: Update** `firestore.rules` posts match block to the functions above.

- [ ] **Step 4: Run** the same emulator command  
  Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add firestore.rules test/firestore.rules.test.mjs
git commit -m "Hide scheduled posts from non-admins in Firestore rules."
```

---

### Task 3: PostService live/scheduled queries and optional createdAt

**Files:**
- Modify: `lib/services/post_service.dart`
- Test: `test/post_test.dart` (add `shouldSendTagNotifications` tests here; keep PostService Firestore I/O unmocked)

**Interfaces:**
- Consumes: `Post.isScheduled`
- Produces:
  - `static bool shouldSendTagNotifications(DateTime createdAt, {DateTime? now})` → `!createdAt.isAfter(now ?? DateTime.now())`
  - `createPost({..., DateTime? createdAt})` uses `createdAt ?? DateTime.now()`; sends tag notifications only if `shouldSendTagNotifications(that time)`
  - `updatePost({..., DateTime? createdAt})` writes `createdAt` as `Timestamp.fromDate` only when `createdAt != null`
  - `getPaginatedPosts` adds `.where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(DateTime.now()))` before `orderBy`
  - `getPostsStream` / `getUserPostsStream` same live filter
  - `static Future<List<Post>> getScheduledPosts({int limit = 50})` → `where createdAt > now`, `orderBy createdAt` ascending, `limit`

- [ ] **Step 1: Write the failing test** in `test/post_test.dart`

```dart
test('shouldSendTagNotifications is false for future createdAt', () {
  final now = DateTime(2026, 12, 14, 12, 0);
  expect(PostService.shouldSendTagNotifications(now, now: now), isTrue);
  expect(
    PostService.shouldSendTagNotifications(
      now.subtract(const Duration(minutes: 1)),
      now: now,
    ),
    isTrue,
  );
  expect(
    PostService.shouldSendTagNotifications(
      now.add(const Duration(minutes: 1)),
      now: now,
    ),
    isFalse,
  );
});
```

- [ ] **Step 2: Run** `flutter test test/post_test.dart`  
  Expected: FAIL (method missing)

- [ ] **Step 3: Implement** `shouldSendTagNotifications`, optional `createdAt` on create/update, live filters, and `getScheduledPosts` in `lib/services/post_service.dart`.

- [ ] **Step 4: Run** `flutter test test/post_test.dart`  
  Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/services/post_service.dart test/post_test.dart
git commit -m "Query live posts and skip tag notifies for scheduled posts."
```

---

### Task 4: Admin date/time field on create and edit

**Files:**
- Create: `lib/widgets/post_date_time_field.dart`
- Modify: `lib/screens/create_post_screen.dart`, `lib/screens/edit_post_screen.dart`
- Test: `test/post_date_time_field_test.dart`

**Interfaces:**
- Consumes: `Post.scheduledSubtitle` is feed-only; this widget uses the helper copy from the spec
- Produces:
  - `class PostDateTimeField extends StatelessWidget` with `DateTime value`, `ValueChanged<DateTime> onChanged`
  - `static DateTime combineDateAndTime(DateTime date, TimeOfDay time)`
  - Label: `Post date & time`
  - If `value.isAfter(DateTime.now())`, show helper `Scheduled — this post will appear then.`
  - On tap: `showDatePicker` (`firstDate: DateTime(1990)`, `lastDate: DateTime(DateTime.now().year + 5)`, `initialDate` clamped into that range) then `showTimePicker` (`initialTime: TimeOfDay.fromDateTime(value)`); call `onChanged(combineDateAndTime(date, time))` only if both pickers return non-null
  - Create/Edit: if `RoleService.isAdmin()`, show the field. Create defaults to `DateTime.now()`; edit defaults to `widget.post.createdAt`. Pass `createdAt` into `PostService.createPost` / `updatePost`.

- [ ] **Step 1: Write the failing test** in `test/post_date_time_field_test.dart`

```dart
testWidgets('shows scheduled helper when value is in the future', (tester) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: PostDateTimeField(
        value: DateTime.now().add(const Duration(days: 1)),
        onChanged: (_) {},
      ),
    ),
  ));
  expect(find.text('Post date & time'), findsOneWidget);
  expect(find.text('Scheduled — this post will appear then.'), findsOneWidget);
});

testWidgets('hides scheduled helper when value is now', (tester) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: PostDateTimeField(
        value: DateTime.now(),
        onChanged: (_) {},
      ),
    ),
  ));
  expect(find.text('Scheduled — this post will appear then.'), findsNothing);
});

test('combineDateAndTime keeps calendar day and clock', () {
  final combined = PostDateTimeField.combineDateAndTime(
    DateTime(2026, 12, 20),
    const TimeOfDay(hour: 21, minute: 5),
  );
  expect(combined, DateTime(2026, 12, 20, 21, 5));
});
```

- [ ] **Step 2: Run** `flutter test test/post_date_time_field_test.dart`  
  Expected: FAIL (library missing)

- [ ] **Step 3: Implement** `PostDateTimeField` and wire it into create/edit for admins only.

- [ ] **Step 4: Run** `flutter test test/post_date_time_field_test.dart test/post_test.dart`  
  Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/widgets/post_date_time_field.dart lib/screens/create_post_screen.dart lib/screens/edit_post_screen.dart test/post_date_time_field_test.dart
git commit -m "Let admins set post date and time on create and edit."
```

---

### Task 5: Updates Scheduled block and admin edit on any post

**Files:**
- Modify: `lib/screens/updates_screen.dart`, `lib/screens/comments_screen.dart`

**Interfaces:**
- Consumes: `PostService.getScheduledPosts`, `Post.isScheduled`, `Post.scheduledSubtitle`, `RoleService.isAdmin()`, `EditPostScreen`
- Produces:
  - `UpdatesScreen` loads `_isAdmin` in `initState` via `RoleService.isAdmin()`. If admin, also loads `_scheduledPosts` from `getScheduledPosts`. `_refreshPosts` reloads both lists.
  - When `_scheduledPosts` is not empty, a `SCHEDULED` header plus compact cards (author, text truncated, `scheduledSubtitle`) sit above the live feed. Card ⋮ is Edit (and Delete if author).
  - Live cards: show the ⋮ menu if `isOwnPost || isAdmin`. Menu items: Edit always when the menu shows; Delete only if `isOwnPost`.
  - `_handleEdit` / `_handleDelete` call `_refreshPosts()` on success.
  - `CommentsScreen` loads `_isAdmin` the same way; app bar ⋮ uses the same Edit/Delete rules. After a successful edit, pop `true` so Updates refreshes.
  - Pass `isAdmin` into `_PostCard` and `_DesktopPostCard`.

No new automated test file: rules + helpers cover behavior; this task is wiring. Verify with `flutter test test/post_test.dart test/post_date_time_field_test.dart`.

- [ ] **Step 1: Implement** the Updates scheduled block, admin edit menu, refresh-after-edit, and comments-screen menu as in Interfaces.

- [ ] **Step 2: Run** `flutter test test/post_test.dart test/post_date_time_field_test.dart`  
  Expected: PASS

- [ ] **Step 3: Commit**

```bash
git add lib/screens/updates_screen.dart lib/screens/comments_screen.dart
git commit -m "Show scheduled posts to admins and let them edit any post date."
```
