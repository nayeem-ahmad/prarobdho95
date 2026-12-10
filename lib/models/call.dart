enum CallMode { voice, video }

enum CallStatus { ringing, accepted, declined, cancelled, missed, ended, busy }

class CallSession {
  final String id;
  final String callerId;
  final String callerName;
  final String? callerPhotoUrl;
  final String calleeId;
  final String calleeName;
  final String? calleePhotoUrl;
  final CallMode mode;
  final CallStatus status;
  final String room;
  final DateTime createdAt;

  const CallSession({
    required this.id,
    required this.callerId,
    required this.callerName,
    this.callerPhotoUrl,
    required this.calleeId,
    required this.calleeName,
    this.calleePhotoUrl,
    required this.mode,
    required this.status,
    required this.room,
    required this.createdAt,
  });

  bool isCaller(String uid) => callerId == uid;
  bool isParty(String uid) => callerId == uid || calleeId == uid;

  String peerName(String uid) => isCaller(uid) ? calleeName : callerName;
  String? peerPhotoUrl(String uid) =>
      isCaller(uid) ? calleePhotoUrl : callerPhotoUrl;

  bool get isActive =>
      status == CallStatus.ringing || status == CallStatus.accepted;

  static String roomFor(String callId) => 'prarobdho-$callId';
  static String identityFor(String uid) =>
      'prarobdho:${uid.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}';

  static CallMode modeFrom(String? value) =>
      value == 'voice' ? CallMode.voice : CallMode.video;

  static CallStatus statusFrom(String? value) {
    switch (value) {
      case 'accepted':
        return CallStatus.accepted;
      case 'declined':
        return CallStatus.declined;
      case 'cancelled':
        return CallStatus.cancelled;
      case 'missed':
        return CallStatus.missed;
      case 'ended':
        return CallStatus.ended;
      case 'busy':
        return CallStatus.busy;
      default:
        return CallStatus.ringing;
    }
  }

  factory CallSession.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    return CallSession(
      id: id,
      callerId: data['callerId'] as String? ?? '',
      callerName: data['callerName'] as String? ?? 'Member',
      callerPhotoUrl: data['callerPhotoUrl'] as String?,
      calleeId: data['calleeId'] as String? ?? '',
      calleeName: data['calleeName'] as String? ?? 'Member',
      calleePhotoUrl: data['calleePhotoUrl'] as String?,
      mode: modeFrom(data['mode'] as String?),
      status: statusFrom(data['status'] as String?),
      room: data['room'] as String? ?? roomFor(id),
      createdAt: DateTime.tryParse(data['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toCreatePayload() {
    return {
      'callerId': callerId,
      'callerName': callerName,
      'callerPhotoUrl': callerPhotoUrl,
      'calleeId': calleeId,
      'calleeName': calleeName,
      'calleePhotoUrl': calleePhotoUrl,
      'mode': mode == CallMode.voice ? 'voice' : 'video',
      'status': 'ringing',
      'room': room,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
