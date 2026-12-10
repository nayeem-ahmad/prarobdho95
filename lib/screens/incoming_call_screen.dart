import 'dart:async';

import 'package:flutter/material.dart';
import '../models/call.dart';
import '../services/calling_service.dart';
import '../theme/app_theme.dart';
import 'call_screen.dart';

class IncomingCallScreen extends StatefulWidget {
  final String callId;

  const IncomingCallScreen({super.key, required this.callId});

  @override
  State<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends State<IncomingCallScreen> {
  StreamSubscription<CallSession?>? _sub;
  CallSession? _call;
  Map<String, dynamic>? _callerProfile;
  String? _profileCallerId;
  bool _acting = false;
  bool _handedOff = false;

  @override
  void initState() {
    super.initState();
    CallingService.isInCall = true;
    _sub = CallingService.watch(widget.callId).listen((call) {
      if (!mounted) return;
      if (call == null || !call.isActive) {
        Navigator.of(context).pop();
        return;
      }
      setState(() => _call = call);
      _loadCallerProfile(call.callerId);
    });
  }

  Future<void> _loadCallerProfile(String callerId) async {
    if (callerId.isEmpty || _profileCallerId == callerId) return;
    _profileCallerId = callerId;
    final profile = await CallingService.loadMemberProfile(callerId);
    if (!mounted) return;
    setState(() => _callerProfile = profile);
  }

  @override
  void dispose() {
    _sub?.cancel();
    if (!_handedOff) CallingService.isInCall = false;
    super.dispose();
  }

  Future<void> _decline() async {
    if (_acting) return;
    _acting = true;
    await CallingService.setStatus(widget.callId, CallStatus.declined);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _accept() async {
    if (_acting || _call == null) return;
    _acting = true;
    final video = _call!.mode == CallMode.video;
    final allowed = await CallingService.requestMedia(video: video);
    if (!allowed) {
      _acting = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Microphone${video ? ' and camera' : ''} permission is required.',
            ),
          ),
        );
      }
      return;
    }
    await CallingService.setStatus(widget.callId, CallStatus.accepted);
    if (!mounted) return;
    _handedOff = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => CallScreen(callId: widget.callId, isCaller: false),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final call = _call;
    final name = CallSession.nonEmpty(_callerProfile?['displayName']) ??
        call?.callerName ??
        'Member';
    final photo = CallSession.nonEmpty(call?.callerPhotoUrl) ??
        CallSession.nonEmpty(_callerProfile?['photoUrl']);
    final video = call?.mode == CallMode.video;
    final facts = call?.factsWithProfile(_callerProfile) ?? const <CallFact>[];

    return Scaffold(
      backgroundColor: const Color(0xFF1A1440),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            children: [
              const Spacer(),
              CircleAvatar(
                radius: 56,
                backgroundColor: AppTheme.primaryColor,
                backgroundImage:
                    photo != null && photo.isNotEmpty ? NetworkImage(photo) : null,
                child: photo == null || photo.isEmpty
                    ? Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(
                          fontSize: 40,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 24),
              Text(
                name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                ),
              ),
              ...facts.map(
                (fact) => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${fact.label}: ${fact.value}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                video ? 'Incoming video call' : 'Incoming voice call',
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _RoundAction(
                    color: const Color(0xFFB91C1C),
                    icon: Icons.call_end,
                    label: 'Decline',
                    onTap: _decline,
                  ),
                  _RoundAction(
                    color: const Color(0xFF15803D),
                    icon: video ? Icons.videocam : Icons.call,
                    label: 'Accept',
                    onTap: _accept,
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _RoundAction({
    required this.color,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 72,
              height: 72,
              child: Icon(icon, color: Colors.white, size: 32),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }
}
