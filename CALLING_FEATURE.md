# ZEGOCLOUD Calling Feature Setup Guide

## Overview
This branch adds voice and video calling functionality to the Prarobdho 95 app using ZEGOCLOUD UIKit.

## Features Added
- ✅ One-on-one voice calls
- ✅ One-on-one video calls
- ✅ Call buttons in user profile screens
- ✅ Android and iOS permissions configured

## Setup Instructions

### 1. Get ZEGOCLOUD Credentials

1. Go to [ZEGOCLOUD Console](https://console.zegocloud.com/)
2. Sign up or log in
3. Create a new project
4. Go to Project Management > My Projects
5. Copy your **App ID** (a number) and **App Sign** (a long string)

### 2. Update Credentials in Code

Open `lib/services/calling_service.dart` and update:

```dart
static const int appID = YOUR_APP_ID_HERE; // Replace with your actual App ID
static const String appSign = 'YOUR_APP_SIGN_HERE'; // Replace with your actual App Sign
```

### 3. Test the Feature

1. Build and run the app on two devices or use device + emulator
2. Login with different accounts on each device
3. Navigate to Directory > View a user's profile
4. You'll see "Voice Call" and "Video Call" buttons below the user's name
5. Click either button to initiate a call

## Files Modified

### New Files
- `lib/services/calling_service.dart` - Calling service wrapper for ZEGOCLOUD

### Modified Files
- `pubspec.yaml` - Added ZEGOCLOUD dependencies
- `lib/screens/user_detail_screen.dart` - Added call buttons
- `android/app/src/main/AndroidManifest.xml` - Added Android permissions
- `ios/Runner/Info.plist` - Added iOS permissions

## Dependencies Added
- `zego_uikit_prebuilt_call: ^4.20.2` - ZEGOCLOUD calling UIKit
- `file_picker: ^10.3.7` - Updated for compatibility

## How It Works

1. When a user clicks a call button, `CallingService.makeCall()` is invoked
2. A unique call ID is generated: `{callerID}_{targetID}_{timestamp}`
3. The app navigates to `ZegoUIKitPrebuiltCall` screen
4. Both users are connected in the same call using the call ID
5. Call UI includes mute, speaker, camera controls automatically
6. When one user leaves, the other is automatically navigated back

## Testing Considerations

- **Real devices recommended**: Audio/video features work best on real devices
- **Network required**: Calls require internet connection
- **Permissions**: First call will request camera/microphone permissions
- **Call invitation**: Current implementation is a direct call (no ring/invitation UI)

## Future Enhancements (Optional)

- [ ] Add call invitation/ringing UI using `zego_uikit_signaling_plugin`
- [ ] Add call history tracking in Firestore
- [ ] Add group calling support
- [ ] Add push notifications for incoming calls
- [ ] Add call recording feature
- [ ] Add screen sharing

## Permissions Summary

### Android
- CAMERA - For video calls
- RECORD_AUDIO - For voice/video calls
- INTERNET - For network connectivity
- BLUETOOTH - For wireless audio devices
- ACCESS_WIFI_STATE, ACCESS_NETWORK_STATE - For network status

### iOS
- NSCameraUsageDescription - For video calls
- NSMicrophoneUsageDescription - For voice/video calls

## Troubleshooting

### "Invalid App ID or App Sign"
- Double-check credentials in `calling_service.dart`
- Ensure no extra spaces or quotes

### Camera/Microphone not working
- Check app has permissions in device settings
- Test on real device (emulator camera may not work)

### Call not connecting
- Ensure both users use different user IDs
- Check internet connection on both devices
- Verify ZEGOCLOUD project is active in console

### Build errors
- Run `flutter clean && flutter pub get`
- Check all permissions are added correctly

## Resources
- [ZEGOCLOUD Documentation](https://docs.zegocloud.com/)
- [Flutter UIKit Prebuilt Call](https://pub.dev/packages/zego_uikit_prebuilt_call)
- [ZEGOCLOUD Console](https://console.zegocloud.com/)
