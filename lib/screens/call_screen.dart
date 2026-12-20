import 'dart:async';

import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import '../models/call.dart';
import '../services/calling_service.dart';
import '../theme/app_theme.dart';

class CallScreen extends StatefulWidget {
  final String callId;
  final bool isCaller;

  const CallScreen({
    super.key,
    required this.callId,
    required this.isCaller,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  StreamSubscription<CallSession?>? _sub;
  Timer? _ringTimer;
  Timer? _durationTimer;
  DateTime? _connectedAt;
  Duration _elapsed = Duration.zero;
  CallSession? _call;
  Room? _room;
  bool _connecting = false;
  bool _connected = false;
  bool _micOn = true;
  bool _camOn = true;
  bool _speakerOn = true;
  String? _error;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    CallingService.isInCall = true;
    _sub = CallingService.watch(widget.callId).listen(_onCall);
    if (widget.isCaller) {
      _ringTimer = Timer(CallingService.ringTimeout, _missIfStillRinging);
    }
  }

  Future<void> _missIfStillRinging() async {
    if (_call?.status == CallStatus.ringing && widget.isCaller) {
      await CallingService.setStatus(widget.callId, CallStatus.missed);
    }
  }

  void _onCall(CallSession? call) {
    if (!mounted || _leaving) return;
    if (call == null) {
      _leave(pop: true);
      return;
    }
    setState(() => _call = call);
    if (call.status == CallStatus.accepted && !_connected && !_connecting) {
      _connect();
    }
    if (!call.isActive) {
      _leave(pop: true, delay: const Duration(milliseconds: 900));
    }
  }

  Future<void> _connect() async {
    setState(() {
      _connecting = true;
      _error = null;
    });
    try {
      final creds = await CallingService.fetchToken(widget.callId);
      final room = Room(
        roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
      );
      room.addListener(_onRoom);
      await room.connect(creds['url']!, creds['token']!);
      await room.localParticipant?.setMicrophoneEnabled(true);
      final video = _call?.mode == CallMode.video;
      if (video) {
        try {
          await room.localParticipant?.setCameraEnabled(true);
        } catch (e) {
          debugPrint('Camera publish failed: $e');
        }
      }
      try {
        await Hardware.instance.setSpeakerphoneOn(true);
      } catch (_) {}
      if (!mounted) {
        await room.disconnect();
        await room.dispose();
        return;
      }
      setState(() {
        _room = room;
        _connected = true;
        _connecting = false;
        _camOn = video;
      });
      _maybeStartDurationClock();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _connecting = false;
        _error = e.toString();
      });
    }
  }

  void _onRoom() {
    if (!mounted) return;
    _maybeStartDurationClock();
    setState(() {});
  }

  void _maybeStartDurationClock() {
    if (_connectedAt != null || !_connected) return;
    if (_room == null || _room!.remoteParticipants.isEmpty) return;
    _connectedAt = DateTime.now();
    _elapsed = Duration.zero;
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _connectedAt == null) return;
      setState(() {
        _elapsed = DateTime.now().difference(_connectedAt!);
      });
    });
  }

  Future<void> _toggleMic() async {
    final next = !_micOn;
    await _room?.localParticipant?.setMicrophoneEnabled(next);
    if (mounted) setState(() => _micOn = next);
  }

  Future<void> _toggleCam() async {
    final next = !_camOn;
    await _room?.localParticipant?.setCameraEnabled(next);
    if (mounted) setState(() => _camOn = next);
  }

  Future<void> _toggleSpeaker() async {
    final next = !_speakerOn;
    try {
      await Hardware.instance.setSpeakerphoneOn(next);
    } catch (_) {}
    if (mounted) setState(() => _speakerOn = next);
  }

  Future<void> _hangUp() async {
    if (_leaving) return;
    final status = _call?.status == CallStatus.ringing
        ? (widget.isCaller ? CallStatus.cancelled : CallStatus.declined)
        : CallStatus.ended;
    final leave = _leave(pop: true);
    try {
      await CallingService.setStatus(widget.callId, status);
    } catch (e) {
      debugPrint('Hangup status failed: $e');
    }
    await leave;
  }

  Future<void> _leave({required bool pop, Duration? delay}) async {
    if (_leaving) return;
    _leaving = true;
    _ringTimer?.cancel();
    _durationTimer?.cancel();
    final room = _room;
    _room = null;
    if (room != null) {
      room.removeListener(_onRoom);
      await room.disconnect();
      await room.dispose();
    }
    CallingService.isInCall = false;
    if (delay != null) await Future<void>.delayed(delay);
    // PopScope(canPop: false) makes maybePop() a no-op, which left the
    // screen stuck on "Call ended". pop() still dismisses this route.
    if (pop && mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ringTimer?.cancel();
    _durationTimer?.cancel();
    final room = _room;
    if (room != null) {
      room.removeListener(_onRoom);
      room.disconnect();
      room.dispose();
    }
    CallingService.isInCall = false;
    super.dispose();
  }

  VideoTrack? _remoteVideo() {
    final room = _room;
    if (room == null) return null;
    for (final participant in room.remoteParticipants.values) {
      for (final pub in participant.videoTrackPublications) {
        final track = pub.track;
        if (track is VideoTrack && !pub.isScreenShare) return track;
      }
    }
    return null;
  }

  VideoTrack? _localVideo() {
    final pub = _room?.localParticipant?.videoTrackPublications
        .where((p) => !p.isScreenShare)
        .firstOrNull;
    final track = pub?.track;
    return track is VideoTrack ? track : null;
  }

  String _statusLabel() {
    if (_error != null) return _error!;
    if (widget.isCaller) {
      if (_call?.status == CallStatus.accepted) {
        if (_connectedAt != null) return formatCallDuration(_elapsed);
        return 'Connecting…';
      }
      return _call?.callerStatusLabel ?? 'Calling…';
    }
    switch (_call?.status) {
      case CallStatus.ringing:
        return 'Connecting…';
      case CallStatus.accepted:
        if (_connectedAt != null) return formatCallDuration(_elapsed);
        return 'Connecting…';
      case CallStatus.declined:
        return 'Declined';
      case CallStatus.cancelled:
        return 'Cancelled';
      case CallStatus.missed:
        return 'No answer';
      case CallStatus.busy:
        return 'Busy';
      case CallStatus.ended:
        return 'Call ended';
      case null:
        return 'Connecting…';
    }
  }

  @override
  Widget build(BuildContext context) {
    final call = _call;
    final uid = call == null
        ? ''
        : (widget.isCaller ? call.callerId : call.calleeId);
    final name = call?.peerName(uid) ?? 'Member';
    final photo = call?.peerPhotoUrl(uid);
    final video = call?.mode == CallMode.video;
    final remote = _remoteVideo();
    final local = _localVideo();
    final label = _statusLabel();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _leaving) return;
        _hangUp();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF1A1440),
        body: Stack(
          children: [
            if (video && remote != null)
              Positioned.fill(
                child: VideoTrackRenderer(
                  remote,
                  fit: VideoViewFit.cover,
                ),
              )
            else
              Positioned.fill(
                child: Container(
                  color: const Color(0xFF1A1440),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 56,
                        backgroundColor: AppTheme.primaryColor,
                        backgroundImage: photo != null && photo.isNotEmpty
                            ? NetworkImage(photo)
                            : null,
                        child: photo == null || photo.isEmpty
                            ? Text(
                                name.isNotEmpty ? name[0].toUpperCase() : '?',
                                style: const TextStyle(
                                  fontSize: 40,
                                  color: Colors.white,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (label.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            if (video && remote != null && label.isNotEmpty)
              Positioned(
                top: MediaQuery.of(context).padding.top + 16,
                left: 16,
                right: 140,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        shadows: [
                          Shadow(color: Colors.black54, blurRadius: 8),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                        shadows: [
                          Shadow(color: Colors.black54, blurRadius: 8),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (video && local != null && _camOn)
              Positioned(
                top: MediaQuery.of(context).padding.top + 16,
                right: 16,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 110,
                    height: 150,
                    child: VideoTrackRenderer(
                      local,
                      fit: VideoViewFit.cover,
                      mirrorMode: VideoViewMirrorMode.mirror,
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  24,
                  20,
                  24,
                  24 + MediaQuery.of(context).padding.bottom,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black87],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _Control(
                      icon: _micOn ? Icons.mic : Icons.mic_off,
                      label: _micOn ? 'Mute' : 'Unmute',
                      onTap: _connected ? _toggleMic : null,
                    ),
                    _Control(
                      icon: _speakerOn ? Icons.volume_up : Icons.hearing,
                      label: 'Speaker',
                      onTap: _toggleSpeaker,
                    ),
                    if (video)
                      _Control(
                        icon: _camOn ? Icons.videocam : Icons.videocam_off,
                        label: _camOn ? 'Camera' : 'Camera off',
                        onTap: _connected ? _toggleCam : null,
                      ),
                    _Control(
                      icon: Icons.call_end,
                      label: 'End',
                      color: const Color(0xFFB91C1C),
                      onTap: _hangUp,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Control extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback? onTap;

  const _Control({
    required this.icon,
    required this.label,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: color ?? Colors.white24,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 56,
              height: 56,
              child: Icon(icon, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}
