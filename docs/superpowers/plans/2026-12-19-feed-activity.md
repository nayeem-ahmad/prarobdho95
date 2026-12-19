# Feed Activity Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (native, this session). Steps use checkbox (`- [ ]`) syntax for tracking. Skip per-task git commits (user forbids commits unless asked).

**Goal:** Add admin-configurable auto activity cards to the Home feed without Cloud Functions or a pagination change.

**Architecture:** Pure `FeedActivity` helpers decide copy, IDs, toggles, cooldown buckets, and meaningful-field diffs. `FeedActivityService` writes deterministic `posts` docs (`postType: member_activity`, `authorUid: system`) from approval, photo upload, and profile save. Compact `ActivityCard` in the existing feed. Settings on `siteContent/settings`. Rules allow only those activity creates.

**Tech Stack:** Flutter, Firestore, existing AppSettings form, `firestore.rules` tests. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-19-feed-activity-design.md`

## Global Constraints

- Do not bump `VERSION` / `pubspec.yaml`.
- Do not commit unless asked.
- Spark: no Cloud Functions. Client writes + rules.
- Missing settings: master/joined/photo on; updated/milestones/grouping/photo-on-update off.
- Cooldown default 24 (clamp 1–168). Group window default 24 (clamp 1–48). Total step 10 (5–100). Dept step 5 (2–50).
- No historical backfill. No CSV import cards. No private fields in text.
- Joined fires on admin approval / admin-add, not pending sign-up.
- Work on `main`. Skip isolated worktrees.

## Review Focus

- A retry of the same join/photo/update does not create a second card (deterministic ID + create-only).
- Turning a type off in Settings stops new cards of that type; existing cards stay.
- Rapid profile saves within 24h produce at most one updated card (bucket ID).
- Grouped joins rewrite one window card; text lists two names plus “N others”.
- Card text never includes phone or email even when those fields changed on the profile.

---

### Task 1: FeedActivity helpers

**Files:**
- Create: `lib/models/feed_activity.dart`
- Test: `test/feed_activity_test.dart`

**Interfaces:**
- Produces: `FeedActivityType { joined, photo, updated, milestone }`. `FeedActivity.postType = 'member_activity'`, `systemAuthorUid = 'system'`, `systemAuthorName = 'Prarobdho 95'`. `publicName(String? name)`, `joinedText({name, department})`, `groupedJoinedText(List<String> names)`, `photoText`, `updatedText`, `milestoneTotalText(int)`, `milestoneDeptText(String dept, int count)`. Doc IDs: `joinedDocId`, `joinedGroupDocId(now, windowHours)`, `photoDocId`, `photoUpdateDocId(uid, now, cooldownHours)`, `updatedDocId(uid, now, cooldownHours)`, `milestoneTotalDocId`, `milestoneDeptDocId`. `windowBucket(now, hours)`. `isFirstPhoto`, `isPhotoChange`, `isMeaningfulProfileChange(before, after)` on fields `professionalDetails|profession|company|country|currentDistrict`. `isMilestone(count, step)` true when `count > 0 && count % step == 0`. `enabledFor(AppSettings, FeedActivityType)` honors master + per-type defaults. `textLooksPrivate(String)`.

- [ ] **Step 1: Write failing tests** in `test/feed_activity_test.dart` covering copy, grouping (1 / 2 / 3+), publicName stripping email/phone, IDs stable for same bucket and different across buckets, first photo vs change, meaningful vs phone-only, milestone 10/20 true and 9 false, enabledFor defaults and master-off, templates `textLooksPrivate` false.
- [ ] **Step 2: Run** `flutter test test/feed_activity_test.dart` — Expected: FAIL (library missing).
- [ ] **Step 3: Implement** `lib/models/feed_activity.dart`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 2: Settings fields + form

**Files:**
- Modify: `lib/models/app_settings.dart`
- Modify: `lib/widgets/app_settings_form.dart`
- Test: `test/app_settings_test.dart`
- Test: `test/app_settings_form_test.dart`

**Interfaces:**
- Produces: `feedActivityEnabled` default true (missing ≠ false). `activityNewMember` default true. `activityPhoto` default true. `activityPhotoOnUpdate` default false. `activityProfileUpdated` default false. `activityMilestones` default false. `activityNewMemberGrouped` default false. `activityGroupWindowHours` default 24 clamp 1–48. `activityProfileCooldownHours` default 24 clamp 1–168. `activityMilestoneTotalStep` default 10 clamp 5–100. `activityMilestoneDeptStep` default 5 clamp 2–50. Form section title `Feed activity`. Keys: `settings-feed-activity`, `settings-activity-joined`, `settings-activity-joined-grouped`, `settings-activity-group-window`, `settings-activity-photo`, `settings-activity-photo-on-update`, `settings-activity-updated`, `settings-activity-cooldown`, `settings-activity-milestones`, `settings-activity-milestone-total`, `settings-activity-milestone-dept`. Group window shown when grouped on; cooldown when profile updated on; milestone numbers when milestones on.

- [ ] **Step 1: Write failing tests** — empty map defaults as above; round-trip; clamps; form shows `Feed activity`; save master off + grouped on + cooldown 12.
- [ ] **Step 2: Run** `flutter test test/app_settings_test.dart test/app_settings_form_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** model + form section. `copyWith` / `==` / `hashCode` / `toMap` include every new field.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 3: Post model activity fields

**Files:**
- Modify: `lib/models/post.dart`
- Test: `test/post_test.dart`

**Interfaces:**
- Produces: `Post.postType`, `activityType`, `linkedMemberUid` (all `String?`), `hidden` (`bool`, default false). `isActivity` true when `postType == FeedActivity.postType`. `visibleInFeed` true when `!hidden`. `fromFirestore` / `toFirestore` / `copyWith` include them. Missing `postType`/`hidden` = regular visible post.

- [ ] **Step 1: Write failing tests** — default post `isActivity` false, `visibleInFeed` true; map with `postType: member_activity` and `hidden: true` → `isActivity` true, `visibleInFeed` false.
- [ ] **Step 2: Run** `flutter test test/post_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** fields. `toFirestore` writes `postType`/`activityType`/`linkedMemberUid`/`hidden` only when set / true so old posts stay lean (`hidden` omitted when false).
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 4: ActivityCard

**Files:**
- Create: `lib/widgets/activity_card.dart`
- Test: `test/activity_card_test.dart`

**Interfaces:**
- Consumes: `Post.isActivity`, `activityType`, `taggedMembers`.
- Produces: `ActivityCard({required Post post, required String currentUserUid, required bool isAdmin, required VoidCallback onLike, required VoidCallback onComment, VoidCallback? onHide, VoidCallback? onDelete, ValueChanged<String>? onOpenMember})`. Key `activity-card`. Compact `Card` color `AppTheme.primaryLighter`. Shows post text. Joined like label `Say hi` (key `activity-say-hi`); other types keep a like control (key `activity-like`). Comment control key `activity-comment`. Admin overflow includes `Hide` and `Delete`. No Edit. Tapping a tagged name calls `onOpenMember`.

- [ ] **Step 1: Write failing widget tests** — joined card shows welcome text and `Say hi`; photo card has no `Say hi`; admin sees Hide and Delete; member does not.
- [ ] **Step 2: Run** `flutter test test/activity_card_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** `ActivityCard`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 5: Firestore rules

**Files:**
- Modify: `firestore.rules`
- Test: `test/firestore.rules.test.mjs`

**Interfaces:**
- Produces: `feedActivityEnabled()` missing/doc missing = on. Per-type: joined/photo missing = on; `activityProfileUpdated` / `activityMilestones` must be true. `isActivityCreate()`: `authorUid == 'system'`, `postType == 'member_activity'`, `activityType` in the four, empty `likedBy`, `commentsCount == 0`, no poll, no image. Photo/updated: `linkedMemberUid == auth.uid` or `isAdmin()`. Joined/milestone: `isAdmin()`. Create allow: existing post create **or** `isActivityCreate()`. Delete: author **or** (`isAdmin()` and `postType == 'member_activity'`). Live-post `commentsCount`-only update allowed for approved members.

- [ ] **Step 1: Write failing rules tests** — member can create `activity_photo_member1` for self when settings on; cannot create joined; cannot create photo for member2; cannot create with `authorUid` self; admin can create joined; member cannot create when master off; admin can delete activity; member cannot; member can increment `commentsCount` on a live activity post; second `set` of the same photo id as an overwrite of `text` fails (update denied except likedBy/commentsCount/admin).
- [ ] **Step 2: Run** `firebase emulators:exec --only firestore "/opt/homebrew/bin/node --test test/firestore.rules.test.mjs"` — Expected: FAIL on new cases.
- [ ] **Step 3: Implement** rules helpers. Keep existing post create for groupAdmin / membersCanPost.
- [ ] **Step 4: Re-run rules tests** — Expected: PASS.

### Task 6: FeedActivityService + call sites

**Files:**
- Create: `lib/services/feed_activity_service.dart`
- Modify: `lib/services/post_service.dart` (replace `createMemberActivityPost`; add `hidePost`; filter hidden in `getPaginatedPosts`)
- Modify: `lib/services/membership_service.dart`
- Modify: `lib/services/firebase_service.dart` (photo upload hook)
- Modify: `lib/screens/profile_screen.dart`
- Modify: `lib/screens/user_detail_screen.dart`
- Modify: `lib/screens/member_form_screen.dart`
- Test: `test/feed_activity_test.dart` (payload / stats helpers if added)

**Interfaces:**
- Produces: `FeedActivityService.recordJoined({uid, name, department, studentId})`, `recordPhoto({uid, name, studentId, beforeUrl, afterUrl})`, `recordProfileUpdate({uid, name, studentId, department, before, after})`. Each loads `AppSettings`, no-ops when disabled, `set`s the deterministic doc (grouped joined: transaction create-or-append `taggedMembers` + rewrite text; admin-only). Swallows write errors so profile/approval still succeeds. `recordJoined` also increments `siteContent/stats` in a transaction and may write milestone cards. `PostService.createMemberActivityPost` becomes a deprecated wrapper that calls `recordProfileUpdate` / `recordJoined` from `type`. `PostService.hidePost(id)` sets `hidden: true`. `getPaginatedPosts` drops `!visibleInFeed`. Photo: `uploadProfilePicture` reads previous `photoUrl` then calls `recordPhoto`. Profile/member-form save calls `recordProfileUpdate` with before/after maps instead of always posting. Member-form **create** calls `recordJoined`.

- [ ] **Step 1: Extend tests** — `FeedActivity.statsAfterIncrement(current, dept)` returns new totals; `groupedMembersText` already covered. Add `test/post_test.dart` or service-free tests for “phone-only before/after is not meaningful”.
- [ ] **Step 2: Run** `flutter test test/feed_activity_test.dart` — Expected: FAIL if new helper missing, else PASS.
- [ ] **Step 3: Implement** service + call sites. Do not call activity from CSV import.
- [ ] **Step 4: Re-run** `flutter test test/feed_activity_test.dart test/post_test.dart` — Expected: PASS.

### Task 7: Home feed uses ActivityCard

**Files:**
- Modify: `lib/screens/updates_screen.dart`
- Modify: `lib/widgets/activity_card.dart` (wire overflow if needed)
- Test: `test/activity_card_test.dart` (already covers card). Optional: `test/desktop_post_card_test.dart` still passes for regular posts.

**Interfaces:**
- Consumes: `Post.isActivity`, `ActivityCard`, `PostService.hidePost`.
- Produces: In `_posts` builders, `post.isActivity` → `ActivityCard` (mobile list and desktop masonry). `_handleHide` confirms then `hidePost` and removes from `_posts`. Admin delete uses existing `_handleDelete`. Like/comment reuse `_handleLike` / `_handleComment`. Skip hidden posts already filtered in service; also skip in the list if present.

- [ ] **Step 1: Write a widget test** if a feed host exists; otherwise assert `ActivityCard` keys and that `desktop_post_card_test` still passes. Add `test/activity_card_test.dart` Hide calls `onHide`.
- [ ] **Step 2: Run** `flutter test test/activity_card_test.dart test/desktop_post_card_test.dart` — Expected: FAIL if onHide missing.
- [ ] **Step 3: Wire** UpdatesScreen.
- [ ] **Step 4: Run** `flutter test test/feed_activity_test.dart test/app_settings_test.dart test/app_settings_form_test.dart test/post_test.dart test/activity_card_test.dart test/desktop_post_card_test.dart` — Expected: PASS.
