# Meet71 calling

Voice and video calls between members use Meet71's LiveKit server for media.
This app handles ringing, accept/decline, and the in-call UI.

## What members see

On another member's profile: **Voice Call** and **Video Call**.
The other person gets an incoming-call screen if the app is open, and an FCM
banner if it is in the background. 45 seconds with no answer is a missed call.

## Setup (once)

### 1. Deploy Meet71 with the Prarobdho token API

Meet71 now has `POST /api/prarobdho/token` (Firebase ID token from this app)
and `POST /api/internal/livekit-token` (service key, for Cloud Functions).
Push Meet71 to `main` so `https://meet.erp71.com/api/prarobdho/token` is live.

Firestore rules and indexes for `calls` are already deployed.

### 2. Optional: FCM when the app is in the background

Foreground ringing uses Firestore and works without Cloud Functions. Background
banners need `notifyIncomingCall`, which requires the Firebase project to be on
Blaze, then:

```bash
firebase deploy --only functions --project prarobdho-95
```

### 3. Test

1. Sign in as two different members on two devices.
2. Open a profile → Voice Call or Video Call.
3. The other device should ring. Accept to join the Meet71 room.

## Files

- `lib/models/call.dart` — call document
- `lib/services/calling_service.dart` — Firestore ringing + token fetch
- `lib/screens/call_screen.dart` — LiveKit in-call UI
- `lib/screens/incoming_call_screen.dart`
- `lib/widgets/call_listener.dart` — incoming calls while signed in
- `functions/index.js` — optional `notifyIncomingCall` (needs Blaze)
- Meet71 `app/api/prarobdho/token/route.ts` — Firebase ID token → LiveKit JWT
- Meet71 `app/api/internal/livekit-token/route.ts` — service-key mint for other 71 apps

## Permissions

Android: camera, microphone, bluetooth, network.
iOS: camera, microphone, background audio.

## Troubleshooting

**"Sign in to Prarobdho 95 first"** / 401 — Meet71 could not verify the Firebase
ID token (wrong project, or Meet71 is not deployed yet).

**"Could not start the Meet71 call (404)"** — Meet71 production does not yet
have `POST /api/prarobdho/token`. Push Meet71 to `main` and wait for the
deploy, then retry.

**"Could not start the Meet71 call"** — LiveKit keys or `NEXT_PUBLIC_LIVEKIT_URL`
are missing on Meet71.

**No ring on the other phone** — that member needs the app open or an FCM token
saved (granted notification permission after sign-in).
