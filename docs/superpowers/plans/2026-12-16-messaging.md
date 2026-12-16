# Messaging Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (native, this session) unless the user picks subagent-driven. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Approved members get 1:1 chat and one live Prarobdho 95 batch room, on a first-class Messages tab, as in-app Firestore text chat.

**Architecture:** `conversations/{id}` with `messages` subcollection. One singleton `batch` doc plus DMs keyed by sorted uid pair. Inbox is two listeners merged on the client (batch doc + `memberIds` array-contains). Unread and mute live on the conversation (`lastReadAtBy`, `mutedBy`) so sends never fan out. `messagingEnabled` on `siteContent/settings` gates UI and rules (missing = on).

**Tech Stack:** Flutter, Cloud Firestore, existing AppSettings / HomeNav / Directory call-target identity. No new packages. No FCM in v1.

**Spec:** This file (approved design below). On implementation start, copy the design section to `docs/superpowers/specs/2026-12-16-messaging-design.md` and this plan to `docs/superpowers/plans/2026-12-16-messaging.md`.

## Global Constraints

- Do not bump `VERSION` / `pubspec.yaml`.
- Do not commit unless asked.
- TDD: failing test before production code; claim done only after a fresh full `flutter test` and firestore rules emulator run.
- Approved members only. Pending users cannot read or send.
- Text only, max 2000 characters. No images, typing, FCM, or extra groups.
- Identity: auth UID; Directory/profile entry uses `DirectoryColumns.callTargetId` (honors `mergedToUid`).
- Missing settings doc / missing `messagingEnabled` = messaging on (same as `callingEnabled`).
- Replace placeholder `match /messages` and do not write chat into that collection. Leave unused `groups` / `events` rules as they are.
- UI is not the only gate: rules also check `messagingEnabled()`.
- Skip git commit steps unless the user asks to commit.

## Review Focus

- Pending member cannot read `conversations/batch` or create a DM.
- Member A cannot read a DM between B and C.
- Muted batch conversation does not increment the tab unread badge.
- `messagingEnabled: false` hides the Messages tab and Message buttons and denies message create.
- `/messages` signed-in resolves to the Messages tab; with the flag off it resolves to Home.

---

## Approved design (locked)

- Live batch room: every approved member can send. Mute in v1.
- 1:1 DMs from profile/Directory **Message** and inbox compose.
- First-class nav: web rail and mobile bar, path `/messages`.
- Inbox first, **Prarobdho 95** pinned. Web master-detail; phone list then thread.
- Web tabs: Home, Directory, Messages, Feedback (, Admin).
- Mobile: Home, Messages, Directory. Can post: Home, Post, Messages, Directory.
- Sender deletes own. Admin/superAdmin (not groupAdmin) deletes any batch message.
- Home feed and Admin Notifications stay as they are.

```
conversations/batch
  type: batch
  title: Prarobdho 95
  lastText, lastAt, lastSenderName
  mutedBy: [uid]
  lastReadAtBy: { uid: timestamp }

conversations/{minUid_maxUid}
  type: dm
  memberIds: [uidA, uidB]
  lastText, lastAt, lastSenderName
  mutedBy, lastReadAtBy

conversations/{id}/messages/{messageId}
  senderId, senderName, senderPhotoUrl, text, createdAt
```

---

### Task 1: Conversation and ChatMessage models

**Files:**
- Create: `lib/models/conversation.dart`
- Create: `lib/models/chat_message.dart`
- Test: `test/conversation_test.dart`

**Interfaces:**
- Produces:
  - `enum ConversationType { dm, batch }`
  - `class Conversation` fields: `id`, `type`, `title` (nullable; batch uses `Prarobdho 95`), `memberIds`, `lastText`, `lastAt`, `lastSenderName`, `mutedBy` (`List<String>`), `lastReadAtBy` (`Map<String, DateTime>`).
  - `static const batchId = 'batch'`
  - `static const batchTitle = 'Prarobdho 95'`
  - `static String dmId(String a, String b)` — sort the two uids, join with `_`.
  - `factory Conversation.fromMap(String id, Map<String, dynamic>? data)`
  - `Map<String, dynamic> toMap()`
  - `bool isMutedBy(String uid)`
  - `bool isUnreadFor(String uid)` — false when muted; false when `lastText` is empty; else `lastAt` after `lastReadAtBy[uid]` (missing read → unread).
  - `static List<Conversation> pinBatchFirst(List<Conversation> items)` — batch (if present) then DMs by `lastAt` desc.
  - `static int unreadCount(List<Conversation> items, String uid)`
  - `class ChatMessage` fields: `id`, `senderId`, `senderName`, `senderPhotoUrl`, `text`, `createdAt`
  - `static const maxTextLength = 2000`
  - `static String? validateText(String raw)` — trim; empty → `'Enter a message'`; over 2000 → `'Message is too long'`; else null.
  - `bool canDelete({required String uid, required bool isAdmin, required ConversationType type})` on ChatMessage — own message, or admin + batch.

- [ ] **Step 1: Write failing tests** in `test/conversation_test.dart`:
  - `dmId('b','a')` equals `dmId('a','b')` and equals `'a_b'`.
  - `fromMap` of `{type:'batch'}` has `ConversationType.batch` and title `Prarobdho 95`.
  - `fromMap` of `{type:'dm', memberIds:['u2','u1']}` has type dm.
  - Unread: never-read with `lastText: 'hi'` is unread; after `lastReadAtBy[uid] >= lastAt` is read; muted is not unread.
  - `pinBatchFirst` puts batch above a newer DM.
  - `unreadCount` skips muted batch, counts unread DM.
  - `validateText('  ')` is `'Enter a message'`; 2001 chars is `'Message is too long'`; `'hello'` is null.
  - `canDelete` own true; other member false; admin on batch true; admin on someone else’s DM false.
- [ ] **Step 2: Run** `flutter test test/conversation_test.dart` — Expected: FAIL (missing library).
- [ ] **Step 3: Implement** the two model files. `fromMap` treats unknown type as `dm`. Parse Firestore `Timestamp` or `DateTime` for `lastAt` / `createdAt`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 2: Settings flag

**Files:**
- Modify: `lib/models/app_settings.dart`
- Modify: `lib/widgets/app_settings_form.dart`
- Test: `test/app_settings_test.dart`
- Test: `test/app_settings_form_test.dart`

**Interfaces:**
- Produces: `AppSettings.messagingEnabled` default `true`; `fromMap` uses `data?['messagingEnabled'] != false` (same pattern as `callingEnabled`). `toMap` / `copyWith` include it. Form `SwitchListTile(key: Key('settings-messaging'), title: Text('Messaging'))` under the calling switch.

- [ ] **Step 1: Write failing tests** — empty map `messagingEnabled` true; `'messagingEnabled': false` round-trips; form save includes false when the switch is off.
- [ ] **Step 2: Run** `flutter test test/app_settings_test.dart test/app_settings_form_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** field, form switch, save map.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 3: HomeNav and AppPaths

**Files:**
- Modify: `lib/utils/home_nav.dart`
- Modify: `lib/utils/app_paths.dart`
- Test: `test/home_nav_test.dart`
- Test: `test/app_paths_test.dart`

**Interfaces:**
- Produces:
  - `enum HomeNavTab { home, directory, messages, updates, feedback, post, admin }` — insert `messages` after `directory` in the enum if that keeps switches exhaustive; order in the enum does not have to match UI order.
  - `HomeNav({required hasAdminAccess, membersCanPost = false, messagingEnabled = true})`
  - Web member: Home, Directory, Messages, Feedback. Web admin: those plus Admin.
  - Mobile member: Home, Messages, Directory. Mobile canPost: Home, Post, Messages, Directory.
  - When `messagingEnabled` is false, omit Messages from both lists (today’s tab lists).
  - `titleFor(HomeNavTab.messages)` → `'Messages'`
  - `AppPaths.messages = '/messages'`
  - `resolveSignedIn('/messages')` returns `/messages`
  - `homeTabFor('/messages')` → `HomeNavTab.messages`
  - `pathForHomeTab(messages)` → `/messages`
  - `keepsHomePath('/messages')` is false (it is a home tab, not an overlay)

- [ ] **Step 1: Write failing tests**
  - Member web tabs: Home, Directory, Messages, Feedback; `webTabAt(2)` Messages; `webTitle(2)` `'Messages'`.
  - Member mobile: Home, Messages, Directory.
  - Admin web includes Messages before Feedback; Admin last.
  - Admin mobile: Home, Post, Messages, Directory; `isMobilePostTab(1)` still true.
  - `messagingEnabled: false` member web is Home, Directory, Feedback; mobile Home, Directory.
  - Paths: signed-in `/messages` stays; `homeTabFor` / `pathForHomeTab` round-trip; `keepsHomePath` false.
- [ ] **Step 2: Run** `flutter test test/home_nav_test.dart test/app_paths_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** enum case, constructor, tab lists, path helpers. Update every `switch` on `HomeNavTab` in `home_nav.dart` and `app_paths.dart`. In `home_screen.dart` add exhaustive `case HomeNavTab.messages:` stubs (`SizedBox()`, existing icon placeholders) so the analyzer stays green; Task 7 replaces those stubs with the real screen and chat icons.
- [ ] **Step 4: Re-run** those two test files — Expected: PASS.

### Task 4: Firestore rules and indexes

**Files:**
- Modify: `firestore.rules`
- Modify: `firestore.indexes.json`
- Test: `test/firestore.rules.test.mjs`

**Interfaces:**
- Produces: `function messagingEnabled()` same shape as `callingEnabled()` (missing doc/field = on).
- Delete `match /messages/{messageId} { ... }`.
- Add:

```
match /conversations/{conversationId} {
  allow read: if isApproved() && messagingEnabled() && conversationVisible();
  allow create: if isApproved() && messagingEnabled() && isValidConversationCreate();
  allow update: if isApproved() && messagingEnabled() && conversationVisible() && isValidConversationUpdate();
  allow delete: if false;

  match /messages/{messageId} {
    allow read: if isApproved() && messagingEnabled() && conversationVisible();
    allow create: if isApproved() && messagingEnabled() && conversationVisible()
                  && request.resource.data.senderId == request.auth.uid
                  && request.resource.data.text is string
                  && request.resource.data.text.size() > 0
                  && request.resource.data.text.size() <= 2000;
    allow update: if false;
    allow delete: if isApproved() && (
      request.auth.uid == resource.data.senderId
      || (conversationId == 'batch' && isAdmin())
    );
  }
}
```

Lock create:

- Batch: `conversationId == 'batch'`, `type == 'batch'`, no requirement on `memberIds`.
- DM: `type == 'dm'`, `memberIds` size 2, both strings, `request.auth.uid` in list, the two ids distinct, `conversationId` equals sorted join (same algorithm as `Conversation.dmId`).

Lock update: participant/approved-batch may change only `lastText`, `lastAt`, `lastSenderName`, `mutedBy`, `lastReadAtBy`. `mutedBy` may add/remove only `request.auth.uid`. `lastReadAtBy` affected keys only `request.auth.uid`. `type` and `memberIds` unchanged.

Index: collection `conversations`, `memberIds` ARRAY_CONTAINS, `lastAt` DESCENDING.

- [ ] **Step 1: Add tests** (use existing `member1`/`member2`/`pending1`/`admin1`/`groupAdmin1` fixtures; add `memberDb2()` for `member2`):
  - Approved member reads/creates `conversations/batch` when settings missing.
  - Pending cannot read batch.
  - Member1 creates DM `member1_member2` with `memberIds: ['member1','member2']`; member2 can read; a third authenticated user (add `member3` in the test or reuse groupAdmin) cannot read that DM.
  - Member1 cannot create a DM whose `memberIds` omit member1.
  - Member1 sends a message under batch; pending cannot.
  - Member1 deletes own message; member2 cannot delete member1’s batch message; admin can; groupAdmin cannot delete someone else’s batch message.
  - Member cannot create a message when `messagingEnabled: false`.
  - Member can `arrayUnion` own uid onto `mutedBy`; cannot add someone else’s uid.
- [ ] **Step 2: Implement** rules helpers and the conversations match. Remove the old `messages` match.
- [ ] **Step 3: Run** `firebase emulators:exec --only firestore "/opt/homebrew/bin/node --test test/firestore.rules.test.mjs"` — Expected: PASS (previous tests still pass; new ones pass). If port 8080 is busy, follow existing project practice to free it.

### Task 5: MessagingService

**Files:**
- Create: `lib/services/messaging_service.dart`
- Test: `test/messaging_service_test.dart` — test only the pure helpers that do not need Firebase (id, payload maps). Do not spin up Firestore in Dart tests.

**Interfaces:**
- Produces (static, same style as `CallingService` / `FeedbackService`):
  - `static Map<String, dynamic> batchCreatePayload()` → type batch, title `Prarobdho 95`, empty lastText, empty mutedBy, empty lastReadAtBy.
  - `static Map<String, dynamic> dmCreatePayload({required String selfUid, required String otherUid})` → type dm, `memberIds` sorted two uids.
  - `static Map<String, dynamic> messagePayload({required String senderId, required String senderName, String? senderPhotoUrl, required String text})` — trimmed text, `createdAt` omitted here and set with `FieldValue.serverTimestamp()` in the write method.
  - Firestore methods used by the screen (implement in this task, covered by rules tests + a thin unit test of payloads):
    - `ensureBatch()` set-merge `conversations/batch` if needed
    - `ensureDm({required String selfUid, required String otherUid})`
    - `watchInbox(String uid)` → `Stream<List<Conversation>>` merging batch snapshot + `where('memberIds', arrayContains: uid) orderBy lastAt desc`, then `pinBatchFirst`
    - `watchMessages(String conversationId, {int limit = 50})`
    - `send({required String conversationId, required String senderId, required String senderName, String? senderPhotoUrl, required String text})` — validateText, batch write message + conversation last*
    - `markRead(String conversationId, String uid)`
    - `setMuted({required String conversationId, required String uid, required bool muted})`

- [ ] **Step 1: Write failing tests** for payloads: batch type/title; dm memberIds sorted; message text trimmed; `dmCreatePayload` uses `Conversation.dmId`.
- [ ] **Step 2: Run** `flutter test test/messaging_service_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** payloads and Firestore methods. `send` throws `StateError(validateText!)` when invalid. Use a `WriteBatch` for send.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 6: Inbox and thread widgets

**Files:**
- Create: `lib/widgets/messages_inbox.dart`
- Create: `lib/widgets/chat_thread.dart`
- Test: `test/messages_inbox_test.dart`
- Test: `test/chat_thread_test.dart`

**Interfaces:**
- Produces presentational widgets that take lists/callbacks (Feedback-screen pattern; no Firebase).
  - `MessagesInbox({required List<Conversation> conversations, required String currentUid, String? selectedId, required ValueChanged<Conversation> onOpen, VoidCallback? onCompose, Key? key})`
    - Keys: `messages-inbox`, `messages-row-${id}`, `messages-compose`
    - Batch row title `Prarobdho 95`. DM title is `title` if set, else `'Member'` (screen fills title from profile later).
    - Unread row shows a `messages-unread-${id}` marker.
    - Empty DMs still show the batch row. If the list is empty, show a synthetic batch row labeled `Prarobdho 95` that calls `onOpen` with a placeholder `Conversation` id `batch`.
    - Compose icon button when `onCompose` is non-null.
  - `ChatThread({required Conversation conversation, required List<ChatMessage> messages, required String currentUid, required bool isAdmin, required ValueChanged<String> onSend, void Function(ChatMessage)? onDelete, VoidCallback? onToggleMute, bool sending = false})`
    - Keys: `chat-thread`, `chat-input`, `chat-send`, `chat-mute`
    - Empty batch copy: `Say hello to the batch.` Empty DM: `Send a message.`
    - Own bubbles vs others. Long-press/menu Delete when `canDelete`.
    - Send no-ops when `validateText` fails; show that string in a `Text` with key `chat-error`.

- [ ] **Step 1: Write failing widget tests** — inbox shows pinned batch then a DM; unread marker on unread DM; compose button; thread empty copy; send calls `onSend` with trimmed text; empty send shows `Enter a message` and does not call `onSend`; mute button present for batch.
- [ ] **Step 2: Run** those two test files — Expected: FAIL.
- [ ] **Step 3: Implement** the widgets. Clay terracotta via `AppTheme`. Newest messages at the bottom (`ListView` reverse or scroll to end).
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 7: Messages screen, nav chrome, entry points

**Files:**
- Create: `lib/screens/messages_screen.dart`
- Create: `lib/widgets/new_message_dialog.dart`
- Modify: `lib/screens/home_screen.dart` — `_screenFor`, `_getMobileDestinations`, `_getWebNavDestinations`, `_nav` to pass `messagingEnabled`, settings listener, icon for Messages (`Icons.chat_bubble_outline` / `Icons.chat_bubble`), optional `Badge` on that icon from `unreadCount`
- Modify: `lib/screens/user_detail_screen.dart` — Message button next to Voice/Video when `messagingEnabled` and not self
- Modify: `lib/widgets/directory_web_table.dart` — `onMessage`, `messagingEnabled` (default true); tooltip `'Message'`; bump `actionWidth` to 220 when messaging or calling needs the extra icon
- Modify: `lib/screens/directory_screen.dart` — pass `onMessage` using `callTargetId`, hide for self
- Test: `test/messages_screen_test.dart`
- Test: `test/directory_web_table_test.dart`
- Test: `test/new_message_dialog_test.dart`

**Interfaces:**
- `MessagesScreen({List<Conversation>? conversations, List<ChatMessage>? messages, String? currentUid, bool isAdmin = false, bool messagingEnabled = true, ValueChanged<String>? onSend, ...})` — optional injected lists for tests; otherwise `MessagingService` streams. Web (`ResponsiveUtils.isDesktop`): inbox | thread. Phone: inbox, push `ChatThread` full screen on open (or swap in-place with a back). InitState calls `ensureBatch()` when not injected.
- `NewMessageDialog({required List<({String id, String name})> members, required ValueChanged<String> onPick})` — search field, tap a row. Exclude self in the screen, not the dialog.
- HomeScreen watches `settings.messagingEnabled` like `membersCanPost`.
- Profile Message: `FilledButton.tonal` / outlined, label `Message`, starts `ensureDm` then `_go(AppPaths.messages)` with selected conversation — if routing cannot pass selected id, push a `ChatThread` route. Preferred: `AppPaths.messages` plus optional `?c=id` ignored by `normalize` today (query stripped). **Do not use query.** Instead `MessagesScreen` accepts `initialConversationId` via an `Inherited` or a small `MessagingNav` holder on `HomeScreen` (`String? _openConversationId`). Profile sets it and `_go(AppPaths.messages)`.
- Directory Message icon uses the same holder.

- [ ] **Step 1: Write failing tests**
  - `MessagesScreen` with injected batch + DM shows both; tapping DM selects it (web) / shows thread (use desktop width 1000 or phone 400 as the existing responsive tests do).
  - Directory table with `messagingEnabled: true` shows tooltip Message; `false` hides it; self row hides it.
  - New message dialog filters by search and `onPick`s the id.
- [ ] **Step 2: Run** those tests — Expected: FAIL.
- [ ] **Step 3: Implement** screen, dialog, HomeScreen switches (Messages destination + `_screenFor`), profile/directory buttons, `MessagingNav` or equivalent field on `HomeScreen`.
- [ ] **Step 4: Re-run** those tests plus `test/home_nav_test.dart` — Expected: PASS.

### Task 8: Flag off, path gate, full suite

**Files:**
- Modify: `lib/utils/app_paths.dart` — `resolveSignedIn('/messages', messagingEnabled: true)` **or** keep path resolution dumb and let `HomeScreen` bounce to Home when the tab is missing (`webIndexOf` already clamps to 0). Prefer HomeScreen: if path is messages and `!messagingEnabled`, `_go(AppPaths.home)`. Add a test at the HomeNav layer (already in Task 3) plus a small `app_paths` test that `/messages` still *names* the tab so deep links work when the flag is on.
- Modify: `firestore.rules` already denies writes when flag off (Task 4).
- Test: extend `test/messages_screen_test.dart` — `messagingEnabled: false` shows no inbox (screen not built because tab gone; widget test can pass `messagingEnabled: false` and expect empty/SizedBox or a short `'Messaging is turned off'` text). Pick one: show `'Messaging is turned off'` so a stale path is not a blank pane.

- [ ] **Step 1: Failing test** for that empty/off copy.
- [ ] **Step 2: Implement**.
- [ ] **Step 3: Run** `flutter test` (full suite) — Expected: all pass, including previous 160+.
- [ ] **Step 4: Run** firestore rules tests again — Expected: PASS.
- [ ] **Step 5: Do not commit.** Do not bump version. Do not deploy rules until asked.

---

## File map

| File | Role |
| --- | --- |
| `lib/models/conversation.dart` | Conversation, type, dmId, unread, pin |
| `lib/models/chat_message.dart` | ChatMessage, validateText, canDelete |
| `lib/services/messaging_service.dart` | Firestore + payloads |
| `lib/widgets/messages_inbox.dart` | Inbox list |
| `lib/widgets/chat_thread.dart` | Thread + composer |
| `lib/widgets/new_message_dialog.dart` | Pick a member |
| `lib/screens/messages_screen.dart` | Web split / phone stack |
| `lib/models/app_settings.dart` | `messagingEnabled` |
| `lib/utils/home_nav.dart` | Messages tab |
| `lib/utils/app_paths.dart` | `/messages` |
| `lib/screens/home_screen.dart` | Chrome + badge + open-conversation |
| `firestore.rules` / `firestore.indexes.json` | conversations |

## Spec coverage

- Live batch + DMs → Tasks 1, 4, 5, 6, 7
- First-class nav → Task 3, 7
- Inbox pinned batch → Tasks 1, 6
- Mute / unread badge → Tasks 1, 5, 7
- Settings flag → Tasks 2, 4, 8
- Profile/Directory Message + mergedToUid → Task 7
- Admin delete batch only → Tasks 1, 4
- No FCM / no images / no extra groups → non-goals, no tasks
- Replace placeholder messages rules → Task 4

## Execution

Recommend **native** (this session, executing-plans): tasks share `HomeNav`, `HomeScreen`, `AppSettings`, and Directory widgets; splitting across subagents will collide on those files. A shipped rules mistake would leak DMs, so one implementer plus a full `flutter test` + rules run at the end is the right gate.
