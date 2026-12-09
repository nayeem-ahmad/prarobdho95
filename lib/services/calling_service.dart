import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CallingService {
  // ZEGOCLOUD credentials
  static const int appID = 1588746791;
  static const String appSign = 'a4f40d6b8a81002d6858d9bfd56b6ffb9a3d58b6e92928c4ef6d76944ff2f108';

  static String getUserID() {
    return FirebaseAuth.instance.currentUser?.uid ?? '';
  }

  static String getUserName() {
    return FirebaseAuth.instance.currentUser?.displayName ?? 'User';
  }

  static void makeCall({
    required BuildContext context,
    required String targetUserID,
    required String targetUserName,
    required bool isVideoCall,
  }) {
    final callID = '${getUserID()}_${targetUserID}_${DateTime.now().millisecondsSinceEpoch}';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ZegoUIKitPrebuiltCall(
          appID: appID,
          appSign: appSign,
          userID: getUserID(),
          userName: getUserName(),
          callID: callID,
          config: isVideoCall
              ? ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall()
              : ZegoUIKitPrebuiltCallConfig.oneOnOneVoiceCall(),
        ),
      ),
    );
  }

  static Widget getCallButton({
    required BuildContext context,
    required String targetUserID,
    required String targetUserName,
    bool isVideo = false,
  }) {
    return IconButton(
      icon: Icon(
        isVideo ? Icons.videocam : Icons.call,
        color: isVideo ? Colors.blue : Colors.green,
      ),
      tooltip: isVideo ? 'Video Call' : 'Voice Call',
      onPressed: () {
        makeCall(
          context: context,
          targetUserID: targetUserID,
          targetUserName: targetUserName,
          isVideoCall: isVideo,
        );
      },
    );
  }
}
