# Calling platform, presence, and ring ack Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Split voice/video calling into independent app vs web switches, show who is in a callable app, and tell the caller when the other phone actually presented the incoming screen.

**Architecture:** `callingEnabled` stays the native-app flag; new `callingEnabledOnWeb` defaults off. Client gates use `kIsWeb`. Presence lives on `presence/{uid}` with a foreground heartbeat. Callee writes `presentedAt` when `IncomingCallScreen` is pushed; caller copy reads that field.

**Tech Stack:** Flutter, Firestore `siteContent/settings`, `calls`, `presence`, existing rules tests.

**Spec:** `docs/superpowers/specs/2026-12-20-calling-platform-settings-design.md`

## Global Constraints

- Do not bump `VERSION` / `pubspec.yaml`.
- Do not commit unless asked.
- Platform test is `kIsWeb` (phone browsers are web).
- Missing `callingEnabled` = on; missing `callingEnabledOnWeb` = off.
- Web-off incoming must not write missed/busy while the app switch is on.
- Heartbeats must not live on `users/{uid}`.
- Skip per-task commits.

## Review Focus

- Web Directory still shows a green badge for someone in the app when web calling is off.
- A web client with calling off ignores an incoming call and leaves status `ringing`.
- Call create succeeds when app is off and web is on.
- Call create fails when both are off.
- Missed with no `presentedAt` shows **Could not reach**; missed after present shows **No answer**.

---

### Task 1: AppSettings platform flags

**Files:**
- Modify: `lib/models/app_settings.dart`
- Test: `test/app_settings_test.dart`

**Interfaces:**
- Produces: `callingEnabledOnWeb` (default false; `fromMap` true only if `== true`). `callingEnabledForClient({required bool isWeb})`. `callingEnabledAnywhere` (`callingEnabled || callingEnabledOnWeb`). `CallIncomingAction { present, ignore, markMissed }` and `incomingAction({required bool isWeb})`: this client on → present; this off and anywhere on → ignore; both off → markMissed. `copyWith` / `toMap` / `==` / `hashCode` include the new field.

- [ ] **Step 1: Write failing tests** — empty map: `callingEnabled` true, `callingEnabledOnWeb` false; `callingEnabledOnWeb: true` round-trips; `callingEnabledForClient(isWeb: true)` follows the web flag; `isWeb: false` follows `callingEnabled`; `incomingAction(isWeb: true)` is ignore when app on web off, present when web on, markMissed when both off.
- [ ] **Step 2: Run** `flutter test test/app_settings_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** the field and helpers.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 2: Settings form

**Files:**
- Modify: `lib/widgets/app_settings_form.dart`
- Test: `test/app_settings_form_test.dart`

**Interfaces:**
- Produces: heading **Voice & video calling**; switch `settings-calling` title **On the app (Android & iOS)**; switch `settings-calling-web` title **On the web**, subtitle **Includes browsers on phones.** Save writes both flags. Existing `settings-calling` tap still sets `callingEnabled` false.

- [ ] **Step 1: Write failing tests** — form shows both titles and the web subtitle; save after tapping `settings-calling-web` sends `callingEnabledOnWeb: true` (defaults start false).
- [ ] **Step 2: Run** `flutter test test/app_settings_form_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** the two switches.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 3: Firestore rules

**Files:**
- Modify: `firestore.rules`
- Test: `test/firestore.rules.test.mjs`

**Interfaces:**
- Produces: `callingEnabledOnWeb()` true only when the field is present and true. Calls create uses `callingEnabled() || callingEnabledOnWeb()`. `match /presence/{uid}`: approved read; owner create/update with only `lastSeen`; owner delete.

- [ ] **Step 1: Add tests** — call create succeeds when `callingEnabled: false` and `callingEnabledOnWeb: true`; fails when both false; member can write own `presence/{uid}` `{lastSeen}`; cannot write another uid; pending cannot write presence; approved can list presence.
- [ ] **Step 2: Implement** rules.
- [ ] **Step 3: Run** `firebase emulators:exec --only firestore "/opt/homebrew/bin/node --test test/firestore.rules.test.mjs"` — Expected: PASS.

### Task 4: presentedAt and caller copy

**Files:**
- Modify: `lib/models/call.dart`
- Test: `test/call_session_test.dart`

**Interfaces:**
- Produces: `CallSession.presentedAt` (`DateTime?`). `fromFirestore` parses ISO `presentedAt`. `toCreatePayload` omits it. `callerStatusLabel`: ringing without presentedAt → `Calling…`; ringing with it → `Ringing…`; missed without → `Could not reach`; missed with → `No answer`; declined/cancelled/busy/ended unchanged (`Declined`, `Cancelled`, `Busy`, `Call ended`).

- [ ] **Step 1: Write failing tests** for parse, omit on create, and the four ringing/missed labels plus declined.
- [ ] **Step 2: Run** `flutter test test/call_session_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** field and `callerStatusLabel`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 5: Presence freshness and badge

**Files:**
- Create: `lib/models/presence.dart`
- Create: `lib/widgets/presence_badge.dart`
- Test: `test/presence_test.dart`
- Test: `test/presence_badge_test.dart`

**Interfaces:**
- Produces: `Presence.heartbeat = Duration(seconds: 10)`, `Presence.freshWindow = Duration(seconds: 25)`, `Presence.isFresh(DateTime? lastSeen, DateTime now)`. `PresenceBadge({required Widget child, required bool online})` with tooltip **Available** and key `presence-dot` only when online.

- [ ] **Step 1: Write failing tests** — lastSeen 10s ago is fresh, 26s ago is not, null is not; badge shows the dot key and Available tooltip when online, hides them when offline.
- [ ] **Step 2: Run** `flutter test test/presence_test.dart test/presence_badge_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** helper and widget.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 6: Directory badge and call-button gate

**Files:**
- Modify: `lib/widgets/directory_web_table.dart`
- Test: `test/directory_web_table_test.dart`

**Interfaces:**
- Consumes: `PresenceBadge`; `DirectoryColumns.callTargetId`.
- Produces: `DirectoryWebTable.onlineIds` (`Set<String>`, default empty). ID avatar wrapped in `PresenceBadge(online: onlineIds.contains(callTargetId))`. `callingEnabled` still hides Voice/Video.

- [ ] **Step 1: Write failing test** — row with `onlineIds: {'u1'}` shows `presence-dot`; other row does not.
- [ ] **Step 2: Run** `flutter test test/directory_web_table_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** `onlineIds` and wrap the ID avatar.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 7: Wire calling, incoming, presence, UI

**Files:**
- Create: `lib/services/presence_service.dart`
- Modify: `lib/services/calling_service.dart`
- Modify: `lib/widgets/call_listener.dart`
- Modify: `lib/screens/call_screen.dart`
- Modify: `lib/screens/directory_screen.dart`
- Modify: `lib/screens/user_detail_screen.dart`
- Modify: `lib/screens/home_screen.dart`

**Interfaces:**
- Consumes: Tasks 1–6.
- Produces: `CallingService.startCall` uses `callingEnabledForClient(isWeb: kIsWeb)`. `CallingService.setPresentedAt(callId)` sets `presentedAt` ISO now. `CallListener` uses `incomingAction`; present path writes `presentedAt` then pushes; ignore writes nothing. `CallScreen._statusLabel` uses `callerStatusLabel` for the caller while ringing/missed. `PresenceService.heartbeat()` / `clear()` / `watchOnlineIds()` on `presence/{uid}`; heartbeat only when signed in and `callingEnabledForClient`; clear on pause/off. Wrap signed-in Home with a presence host next to `CallListener`. Directory and profile pass `callingEnabledForClient` into call buttons and `onlineIds` from `watchOnlineIds`. Profile header avatar uses `PresenceBadge`. Mobile Directory row avatar uses `PresenceBadge` via `callTargetId`.

- [ ] **Step 1: Implement** wiring.
- [ ] **Step 2: Run** `flutter test` — Expected: all pass.
- [ ] **Step 3: Run** rules tests — Expected: PASS.
