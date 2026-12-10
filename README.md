# Prarobdho 95

Alumni network app for the Prarobdho 95 university batch. Directory, profiles, posts, memories, notifications, and calling.

Forked from [ndc95](https://github.com/nayeem-ahmad/ndc95) and rebranded for this batch.

## Stack

- Flutter 3.9+
- Firebase Auth, Firestore, Storage, Cloud Messaging, Cloud Functions
- Google Sign-In
- Meet71 (LiveKit) for voice/video calls

## Package

- App name: **Prarobdho 95**
- Dart package: `prarobdho95`
- Android / iOS id: `com.nayeemahmad.prarobdho95`

## Getting started

```bash
git clone https://github.com/nayeem-ahmad/prarobdho95.git
cd prarobdho95
flutter pub get
```

### Firebase (required before the app will run)

This repo does **not** share the NDC95 Firebase project. Create a new Firebase project, then:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Enable Authentication (Google and Email/Password), Cloud Firestore, Storage, and Cloud Messaging. See [docs/FIREBASE_SETUP.md](docs/FIREBASE_SETUP.md).

After `flutterfire configure`, replace the placeholder Web client ID in:

- `web/index.html` (`google-signin-client_id`)
- `lib/services/firebase_service.dart` (`GoogleSignIn.clientId` for web)

## Run

```bash
flutter run
```

## Release APK

```bash
./release.sh
```

This builds a release APK and uploads it to [Firebase App Distribution](https://console.firebase.google.com/project/prarobdho-95/appdistribution). Testers in the `internal` group get an email invite.

Add tester emails to `firebase/testers.txt`, then:

```bash
firebase appdistribution:testers:add --file firebase/testers.txt --group-alias internal --project prarobdho-95
```

Set `DRIVE_FILE_ID` if you also want the script to update a Google Drive file.

## Calling

Voice and video calls use Meet71's LiveKit server. Ringing lives in this app (Firestore). See [CALLING_FEATURE.md](CALLING_FEATURE.md).

## License

MIT
