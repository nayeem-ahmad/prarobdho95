# Phone Authentication Setup Guide

Your phone number **+8801714111977** was found successfully! ✅

However, you need to complete Firebase Phone Authentication setup:

## Step 1: Enable Phone Authentication in Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **prarobdho95**
3. Navigate to **Authentication** → **Sign-in method** tab
4. Find **Phone** in the list of providers
5. Click on **Phone** and toggle it to **Enabled**
6. Click **Save**

## Step 2: Add App SHA-1 and SHA-256 Fingerprints (CRITICAL)

Phone authentication requires your app's signing certificates to be registered.

### Get Your Debug SHA-1 and SHA-256:

```bash
cd android
./gradlew signingReport
```

Or use keytool directly:

```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

### Copy the SHA-1 and SHA-256 values from the output.

### Add to Firebase Console:

1. In Firebase Console, go to **Project Settings** (gear icon)
2. Scroll down to **Your apps** section
3. Find your Android app (com.nayeemahmad.prarobdho95)
4. Click **Add fingerprint**
5. Paste your **SHA-1** value
6. Click **Add fingerprint** again
7. Paste your **SHA-256** value
8. Click **Save**

### Download Updated google-services.json:

1. In the same **Your apps** section
2. Click the **Download google-services.json** button
3. Replace the file in your project: `android/app/google-services.json`

## Step 3: Rebuild Your App

After completing the above steps:

```bash
flutter clean
flutter pub get
flutter run
```

## Testing Phone Authentication

Once configured, you can:
1. Switch to "Phone" tab on sign-in screen
2. Enter: **+8801714111977** (or just **01714111977**)
3. Click "Sign In with Phone"
4. You'll receive an SMS with a 6-digit code
5. Enter the code to sign in

## Troubleshooting

If you still see errors:
- Make sure you've waited 2-3 minutes after adding fingerprints for changes to propagate
- Verify the package name matches: **com.nayeemahmad.prarobdho95**
- Check that you downloaded and replaced google-services.json
- Run `flutter clean` before rebuilding

## Production Setup

For release builds, you'll also need to add your release keystore SHA-1/SHA-256:

```bash
keytool -list -v -keystore /path/to/your-release-key.keystore -alias your-key-alias
```
