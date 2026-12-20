# Calling: app vs web, presence, ring ack

**Date:** 2026-12-21  
**Status:** Approved  
**Parent:** `2026-12-16-admin-settings-design.md`

## Intent

Admins turn voice/video calling on for the native Android/iOS app independently from Flutter web (including phone browsers). Members can see who is in the app and callable. The caller can see when the other person’s app has actually presented the incoming screen. First use: app on, web off.

## Goals

- Two Admin Settings switches under **Voice & video calling**:
  - **On the app (Android & iOS)** — existing `callingEnabled` (missing doc/field = on).
  - **On the web** — new `callingEnabledOnWeb` (missing field = off). Phone browsers count as web (`kIsWeb`).
- On a platform that is off: hide Directory and profile call buttons; `startCall` no-ops with “Calling is turned off.”; incoming UI does not present.
- Green “available” mark on Directory and profile when that member’s **callable client** is in the foreground.
- Caller copy moves from **Calling…** to **Ringing…** only after the callee app writes that it presented the incoming screen.
- Firestore still gates `calls` create: deny only when **both** platform switches are off.

## Non-goals

- Separate voice vs video switches.
- Per-user or per-device settings.
- True server-side platform enforcement (Auth looks the same from web and the app).
- Splitting messaging the same way.
- CallKit / full-screen native incoming, FCM delivery receipts, or “they heard the phone.”
- Meet71 presence (different user set).
- Bumping `VERSION` / `pubspec.yaml`.
- Green dots on Home classmates, Insights, or Messages.

## Anti-goals

- A web client that is off marking an incoming call **missed** or **busy** (that would cancel the ring on the callee’s phone).
- Heartbeats on `users/{uid}` (Directory already streams those docs; every tick would refresh the whole list).
- Changing `callingEnabled` so old APKs break in the “app on, web off” state.
- Both switches off still allowing `calls` create.
- Treating an FCM banner as “actually ringing.”

## Constraints

- Same `siteContent/settings` doc, admin/superAdmin Settings only.
- Firestore cannot tell web from native. Web-off is enforced in the shipped client. An old cached web tab can still place a call until it refreshes.
- Old APKs only read `callingEnabled`. “App on, web off” keeps working for them. “App off, web on” will still ring-kill on those old APKs.
- Foreground in-app ring is the honest callable signal. Background FCM stays optional and unchanged.

## Approaches

### App vs web

1. **Two independent switches** (chosen). App and web can each be on without the other.
2. Master switch plus “Also on web.” Rejected: cannot run web only.
3. Hardcode web off. Rejected: the request was a Settings option.

### Presence

1. **Separate `presence/{uid}` + foreground heartbeat** (chosen). Directory can stream this collection without rewriting profile docs. Green means lastSeen is fresh.
2. `lastSeen` on `users/{uid}`. Rejected: heartbeat would churn the Directory snapshot.
3. Realtime Database `onDisconnect`. Extra product for a batch this size; pause/resume on the Flutter app is enough.
4. Meet71 `/api/internal/presence`. Wrong identities.

### Ring ack

1. **`presentedAt` on the call doc** (chosen). Written once when `IncomingCallScreen` is actually pushed. Status stays `ringing` until accept/decline/miss. Caller watches the same doc.
2. New status `delivered`. Rejected: more state machine, same information.
3. Cloud Function / FCM send as the ack. Rejected: that is “we tried to notify,” not “their app showed the screen.”

## Product

### Settings

```
Admin → Settings

Voice & video calling
  On the app (Android & iOS)     [on]
  On the web                     [off]
```

Web subtitle: **Includes browsers on phones.**

**This client off, the other on:** hide buttons and ignore incoming; do not write missed/busy.

**Both off:** hide buttons, `startCall` no-ops, incoming marked missed, Firestore create denied.

### Presence

Green badge on the member avatar (Directory mobile row, web table ID cell, profile header). Tooltip / semantics: **Available**. Missing or stale presence: no badge.

```
 [photo •]  Name
            ID · Dept
```

Heartbeat runs only while this client is signed in, approved, `callingEnabledForClient` is true, and the app is in the **foreground**. Background, pause, detach, sign-out, or calling off for this client: delete own `presence/{uid}` so the badge drops immediately.

Web with calling off does not publish presence. Web Directory still **shows** badges for people who are in the app.

CSV rows use `DirectoryColumns.callTargetId` (merged auth uid) as the presence id, same as calls.

### Caller ring

```
Calling…         we placed the call (no presentedAt yet)
Ringing…         callee app presented IncomingCallScreen
No answer        45s after present, or they never accepted
Could not reach  45s, presentedAt never arrived
Declined / Busy / Cancelled  unchanged
```

Callee still sees the incoming screen as today. FCM banners, if deployed, stay extra and do not flip the caller to Ringing….

## Firestore

`siteContent/settings`:

```
callingEnabled: bool          // native app; default true; missing = on
callingEnabledOnWeb: bool     // Flutter web; default false; missing = off
```

Calls create: `callingEnabled()` **or** (`callingEnabledOnWeb` present and true). Missing settings doc still allows create (app on).

Call docs may include `presentedAt` (ISO string or timestamp). Callee already may update a call they are a party to; write `presentedAt` only if absent and status is still `ringing`.

`presence/{uid}`:

```
lastSeen: timestamp    // server timestamp
```

Approved members may read the collection. Owner may create/update/delete only their own doc. No other fields.

## Client

- `AppSettings.callingEnabledForClient({required bool isWeb})` — web uses `callingEnabledOnWeb`, otherwise `callingEnabled`.
- Directory, profile, `CallingService.startCall`, `CallListener`, and the presence heartbeat all use that helper with `kIsWeb`.
- `PresenceService`: 10s heartbeat, 25s freshness window, `WidgetsBindingObserver` for resume/pause, wired next to `CallListener` for signed-in approved members.
- `CallListener`: when this client is off and the other platform is on, ignore incoming (do not set missed). When both off, mark missed as today. When presenting, `setPresentedAt` then push `IncomingCallScreen`.
- `CallScreen._statusLabel` for the caller: ringing without `presentedAt` → Calling…; with it → Ringing…; missed without it → Could not reach; missed with it → No answer.

## Left to the builder

Widget keys, exact badge size/color (green on the existing avatar), ISO vs Timestamp for `presentedAt` (match `createdAt` strings unless Timestamp is simpler), and whether presence stream is the whole collection (fine for this batch) or per-row gets.
