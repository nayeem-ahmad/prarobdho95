import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import '../app_navigator.dart';
import '../models/call.dart';
import '../screens/call_screen.dart';
import 'app_settings_service.dart';
import 'firebase_service.dart';

class CallingService {
  static const ringTimeout = Duration(seconds: 45);
  static const meet71Url = String.fromEnvironment(
    'MEET71_URL',
    defaultValue: 'https://meet.erp71.com',
  );

  static final _calls = FirebaseService.firestore.collection('calls');
  static bool isInCall = false;

  static Stream<CallSession?> watch(String callId) {
    return _calls.doc(callId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return CallSession.fromFirestore(doc.id, doc.data()!);
    });
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> incomingFor(String uid) {
    return _calls
        .where('calleeId', isEqualTo: uid)
        .where('status', isEqualTo: 'ringing')
        .snapshots();
  }

  static Future<void> setStatus(String callId, CallStatus status) {
    return _calls.doc(callId).update({
      'status': status.name,
      if (status != CallStatus.ringing && status != CallStatus.accepted)
        'endedAt': DateTime.now().toIso8601String(),
    });
  }

  static Future<void> setPresentedAt(String callId) {
    return _calls.doc(callId).update({
      'presentedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static Future<Map<String, String>> fetchToken(String callId) async {
    final user = FirebaseService.currentUser;
    if (user == null) throw 'Sign in to join a call.';
    final idToken = await user.getIdToken();
    if (idToken == null) throw 'Could not verify your session.';
    final res = await http.post(
      Uri.parse('$meet71Url/api/prarobdho/token'),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'room': CallSession.roomFor(callId),
        'identity': CallSession.identityFor(user.uid),
        'name': _memberName(user.displayName),
      }),
    );
    dynamic body;
    try {
      body = jsonDecode(res.body);
    } catch (_) {
      throw 'Could not start the Meet71 call (${res.statusCode}).';
    }
    if (res.statusCode != 200) {
      final error = body is Map ? body['error'] : null;
      final message = error is Map ? error['message'] : null;
      throw message is String && message.isNotEmpty
          ? message
          : 'Could not start the Meet71 call (${res.statusCode}).';
    }
    final data = body is Map ? body['data'] ?? body : null;
    final token = data is Map ? data['token'] as String? : null;
    final url = data is Map ? data['url'] as String? : null;
    if (token == null || url == null) {
      throw 'Could not start the Meet71 call.';
    }
    return {'token': token, 'url': url};
  }

  static Future<void> syncPushToken() async {
    try {
      await FirebaseService.requestNotificationPermissions();
      final uid = FirebaseService.currentUser?.uid;
      if (uid == null) return;
      final token = await FirebaseService.getFCMToken();
      if (token == null) return;
      await FirebaseService.firestore.collection('users').doc(uid).set({
        'fcmToken': token,
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('FCM token sync failed: $e');
    }
  }

  static Future<bool> requestMedia({required bool video}) async {
    if (kIsWeb) return true;
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) return false;
    if (!video) return true;
    final cam = await Permission.camera.request();
    return cam.isGranted;
  }

  static Future<void> startCall({
    required BuildContext context,
    required String targetUserId,
    required String targetUserName,
    String? targetPhotoUrl,
    required bool isVideo,
  }) async {
    final user = FirebaseService.currentUser;
    if (user == null) {
      _toast(context, 'Sign in to place a call.');
      return;
    }
    if (user.uid == targetUserId) {
      _toast(context, 'You cannot call yourself.');
      return;
    }
    final settings = await AppSettingsService.load();
    if (!settings.callingEnabledForClient(isWeb: kIsWeb)) {
      if (context.mounted) {
        _toast(context, 'Calling is turned off.');
      }
      return;
    }
    if (isInCall) {
      _toast(context, 'You are already on a call.');
      return;
    }

    final allowed = await requestMedia(video: isVideo);
    if (!allowed) {
      if (context.mounted) {
        _toast(context, 'Microphone${isVideo ? ' and camera' : ''} permission is required.');
      }
      return;
    }

    final profile = await loadMemberProfile(user.uid);

    final callRef = _calls.doc();
    final session = CallSession(
      id: callRef.id,
      callerId: user.uid,
      callerName: CallSession.nonEmpty(profile?['displayName']) ??
          _memberName(user.displayName),
      callerPhotoUrl:
          CallSession.nonEmpty(profile?['photoUrl']) ?? user.photoURL,
      callerStudentId: CallSession.nonEmpty(profile?['studentId']),
      callerDept: CallSession.deptFromProfile(profile),
      callerProfession: CallSession.nonEmpty(profile?['profession']),
      calleeId: targetUserId,
      calleeName: targetUserName,
      calleePhotoUrl: targetPhotoUrl,
      mode: isVideo ? CallMode.video : CallMode.voice,
      status: CallStatus.ringing,
      room: CallSession.roomFor(callRef.id),
      createdAt: DateTime.now().toUtc(),
    );

    await callRef.set(session.toCreatePayload());

    final nav = context.mounted ? Navigator.of(context) : AppNavigator.state;
    await nav?.push(
      MaterialPageRoute(
        builder: (_) => CallScreen(callId: callRef.id, isCaller: true),
      ),
    );
  }

  /// Directory profile for a member. Prefers `users/{uid}`, then a richer
  /// record with the same email (CSV imports keep studentId on that doc).
  static Future<Map<String, dynamic>?> loadMemberProfile(String uid) async {
    try {
      final snap = await FirebaseService.getUserProfile(uid);
      final data = snap.data() as Map<String, dynamic>?;
      if (CallSession.nonEmpty(data?['studentId']) != null &&
          CallSession.nonEmpty(data?['profession']) != null) {
        return data;
      }
      final email = CallSession.nonEmpty(data?['email']);
      if (email == null) return data;
      final emails = {email, email.toLowerCase()};
      Map<String, dynamic>? best = data;
      var bestScore = _profileScore(data);
      for (final candidateEmail in emails) {
        final matches = await FirebaseService.firestore
            .collection('users')
            .where('email', isEqualTo: candidateEmail)
            .limit(5)
            .get();
        for (final doc in matches.docs) {
          final candidate = doc.data();
          final score = _profileScore(candidate);
          if (score > bestScore) {
            best = candidate;
            bestScore = score;
          }
        }
      }
      return best;
    } catch (e) {
      debugPrint('Member profile lookup failed: $e');
      return null;
    }
  }

  static int _profileScore(Map<String, dynamic>? data) {
    if (data == null) return 0;
    var score = 0;
    if (CallSession.nonEmpty(data['studentId']) != null) score += 4;
    if (CallSession.deptFromProfile(data) != null) score += 2;
    if (CallSession.nonEmpty(data['profession']) != null) score += 2;
    if (CallSession.nonEmpty(data['photoUrl']) != null) score += 1;
    return score;
  }

  static String _memberName(String? value) {
    final name = value?.trim() ?? '';
    return name.isEmpty ? 'Member' : name;
  }

  static void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}
