# Admin Settings

**Date:** 2026-12-16  
**Status:** Approved

## Intent

Admins turn calling and member posting on or off, and tune web Home column widths, without a new app release. Changes apply live to the batch.

## Goals

- Admin/superAdmin get a Settings screen from the Admin grid (same access as Edit Home).
- One calling switch covers voice and video.
- One posting switch lets approved members create posts. groupAdmin+ can always post.
- Home column controls: side width, second-column breakpoint, max post columns (1 / 2 / 3), third-column breakpoint when max is 3.
- Missing settings doc behaves exactly as today.
- Firestore enforces posting and calling; the UI cannot be the only gate.

## Non-goals

- Per-user or per-device settings.
- Separate voice vs video switches.
- groupAdmin editing Settings.
- Changing who can like, comment, or vote.
- Bumping `VERSION` / `pubspec.yaml`.

## Anti-goals

- Putting flags on `siteContent/home` (a Home save must not clobber settings).
- UI-only posting or calling flags (old clients must not create posts or ring people).
- A blank Settings save wiping defaults.

## Constraints

- Flutter web + mobile; Admin tile is admin+ only (`RoleService.isAdmin`).
- `siteContent/{docId}` already allows approved read and admin write. Reuse that collection.
- Post create today: `isGroupAdmin()` and own `authorUid`. Call create today: any approved member.
- `HomeNav.canPost` is currently `hasAdminAccess`. Member mobile has no Post tab; web Create Post and the desktop composer are groupAdmin+.
- Home layout today: side 320px, second column at window 1400, never three.

## Approaches

1. **Settings screen + `siteContent/settings`** (chosen). Live stream; rules can `get()` the same doc.
2. Fields on `siteContent/home`. Cheaper; mixes CMS with config.
3. Firebase Remote Config. Not in the app; rules cannot read it.

## Product

```
Admin → Settings

Voice & video calling          [on]
Members can create posts       [off]

Home columns
  Side width                   320 px   (240–480)
  Second column from           1400 px
  Max post columns             1 / 2 / 3
  Third column from            1800 px  (shown when max is 3)
```

**Calling off:** hide Directory and profile call buttons; `CallingService.startCall` no-ops; incoming listener does not present a ring (mark busy/missed if a stale call arrives); Firestore `calls` create denied.

**Members can post on:** approved members get web Create Post on Home, the desktop composer, and the mobile Post tab. groupAdmin+ keep posting when the switch is off.

**Columns:** `HomeFeedLayout` reads the settings. Phone / web &lt; 900 stays stacked (no side). Desktop still starts at width ≥ 900. Clamp side 240–480, max columns 1–3, breakpoints ≥ 900. Invalid or missing fields fall back to 320 / 1400 / 2 / 1800.

## Firestore

Document `siteContent/settings`:

```
callingEnabled: bool        // default true
membersCanPost: bool        // default false
sideColumnWidth: number     // default 320
twoColumnMinWindowWidth: number   // default 1400
maxFeedColumns: number      // default 2
threeColumnMinWindowWidth: number // default 1800
```

Posts create: `isGroupAdmin()` **or** (`isApproved()` and `membersCanPost == true`), still own `authorUid`; future-dated create remains admin-only.

Calls create: also requires `callingEnabled == true` (missing field counts as true).

## Left to the builder

Widget details (switch vs slider vs number field), service/model names, how `HomeNav` takes `membersCanPost` without breaking existing tests, and exact clamp/save validation.
