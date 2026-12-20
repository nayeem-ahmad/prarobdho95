import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/presence.dart';
import 'app_settings_service.dart';
import 'firebase_service.dart';

class PresenceService {
  static CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseService.firestore.collection('presence');

  static DateTime? lastSeenFrom(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static Future<void> heartbeat() async {
    final uid = FirebaseService.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    try {
      await _col.doc(uid).set({
        'lastSeen': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Presence heartbeat failed: $e');
    }
  }

  static Future<void> clear() async {
    final uid = FirebaseService.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    try {
      await _col.doc(uid).delete();
    } catch (e) {
      debugPrint('Presence clear failed: $e');
    }
  }

  static Set<String> onlineIdsFrom(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    DateTime now,
  ) {
    return {
      for (final doc in docs)
        if (Presence.isFresh(lastSeenFrom(doc.data()['lastSeen']), now)) doc.id,
    };
  }

  static Stream<Set<String>> watchOnlineIds() {
    return Stream<Set<String>>.multi((listener) {
      QuerySnapshot<Map<String, dynamic>>? latest;
      void emit() {
        final snap = latest;
        if (snap == null) {
          listener.add({});
          return;
        }
        listener.add(onlineIdsFrom(snap.docs, DateTime.now()));
      }

      final sub = _col.snapshots().listen(
        (snap) {
          latest = snap;
          emit();
        },
        onError: listener.addError,
      );
      final timer = Timer.periodic(Presence.heartbeat, (_) => emit());
      listener.onCancel = () {
        sub.cancel();
        timer.cancel();
      };
    });
  }
}

class PresenceHost extends StatefulWidget {
  const PresenceHost({super.key, required this.child});

  final Widget child;

  @override
  State<PresenceHost> createState() => _PresenceHostState();
}

class _PresenceHostState extends State<PresenceHost>
    with WidgetsBindingObserver {
  StreamSubscription<AppSettings>? _settingsSub;
  Timer? _timer;
  bool _enabled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settingsSub = AppSettingsService.watch().listen((settings) {
      final enabled = settings.callingEnabledForClient(isWeb: kIsWeb);
      if (enabled == _enabled) return;
      _enabled = enabled;
      if (_enabled) {
        _start();
      } else {
        _stop();
      }
    });
  }

  void _start() {
    PresenceService.heartbeat();
    _timer ??= Timer.periodic(Presence.heartbeat, (_) {
      PresenceService.heartbeat();
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    PresenceService.clear();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_enabled) return;
    if (state == AppLifecycleState.resumed) {
      _start();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settingsSub?.cancel();
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
