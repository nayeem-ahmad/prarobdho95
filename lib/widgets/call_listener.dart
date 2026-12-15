import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../app_navigator.dart';
import '../models/call.dart';
import '../screens/incoming_call_screen.dart';
import '../services/app_settings_service.dart';
import '../services/calling_service.dart';
import '../services/firebase_service.dart';

class CallListener extends StatefulWidget {
  final Widget child;

  const CallListener({super.key, required this.child});

  @override
  State<CallListener> createState() => _CallListenerState();
}

class _CallListenerState extends State<CallListener> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  StreamSubscription? _settingsSub;
  String? _shownCallId;
  bool _callingEnabled = true;

  @override
  void initState() {
    super.initState();
    CallingService.syncPushToken();
    _settingsSub = AppSettingsService.watch().listen((settings) {
      _callingEnabled = settings.callingEnabled;
    });
    final uid = FirebaseService.currentUser?.uid;
    if (uid == null) return;
    _sub = CallingService.incomingFor(uid).listen(
      _onIncoming,
      onError: (e) => debugPrint('Incoming call listener: $e'),
    );
  }

  void _onIncoming(QuerySnapshot<Map<String, dynamic>> snap) {
    if (snap.docs.isEmpty) return;
    final doc = snap.docs.first;
    if (_shownCallId == doc.id) return;
    if (!_callingEnabled) {
      CallingService.setStatus(doc.id, CallStatus.missed);
      return;
    }
    if (CallingService.isInCall) {
      CallingService.setStatus(doc.id, CallStatus.busy);
      return;
    }
    final nav = AppNavigator.state;
    if (nav == null) return;
    _shownCallId = doc.id;
    nav.push(
      MaterialPageRoute(
        builder: (_) => IncomingCallScreen(callId: doc.id),
      ),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _settingsSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
