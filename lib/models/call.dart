enum CallMode { voice, video }

enum CallStatus { ringing, accepted, declined, cancelled, missed, ended, busy }

class CallFact {
  final String label;
  final String value;

  const CallFact(this.label, this.value);
}

class CallSession {
  final String id;
  final String callerId;
  final String callerName;
  final String? callerPhotoUrl;
  final String? callerStudentId;
  final String? callerDept;
  final String? callerProfession;
  final String calleeId;
  final String calleeName;
  final String? calleePhotoUrl;
  final CallMode mode;
  final CallStatus status;
  final String room;
  final DateTime createdAt;
  final DateTime? presentedAt;

  const CallSession({
    required this.id,
    required this.callerId,
    required this.callerName,
    this.callerPhotoUrl,
    this.callerStudentId,
    this.callerDept,
    this.callerProfession,
    required this.calleeId,
    required this.calleeName,
    this.calleePhotoUrl,
    required this.mode,
    required this.status,
    required this.room,
    required this.createdAt,
    this.presentedAt,
  });

  bool isCaller(String uid) => callerId == uid;
  bool isParty(String uid) => callerId == uid || calleeId == uid;

  String peerName(String uid) => isCaller(uid) ? calleeName : callerName;
  String? peerPhotoUrl(String uid) =>
      isCaller(uid) ? calleePhotoUrl : callerPhotoUrl;

  bool get isActive =>
      status == CallStatus.ringing || status == CallStatus.accepted;

  List<CallFact> get callerFacts => factsWithProfile();

  List<CallFact> factsWithProfile([Map<String, dynamic>? profile]) {
    final studentId =
        nonEmpty(callerStudentId) ?? nonEmpty(profile?['studentId']);
    final dept = nonEmpty(callerDept) ?? deptFromProfile(profile);
    final profession =
        nonEmpty(callerProfession) ?? nonEmpty(profile?['profession']);
    return [
      if (studentId != null) CallFact('Student ID', studentId),
      if (dept != null) CallFact('Dept', dept),
      if (profession != null) CallFact('Profession', profession),
    ];
  }

  static String? nonEmpty(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty || text == '-') return null;
    return text;
  }

  static String? deptFromProfile(Map<String, dynamic>? data) {
    if (data == null) return null;
    final group = nonEmpty(data['group']);
    if (group != null) return group;
    final studentId = nonEmpty(data['studentId']);
    if (studentId != null && studentId.length >= 3) {
      return studentId.substring(2, 3);
    }
    return nonEmpty(data['department']) ?? nonEmpty(data['graduationSubject']);
  }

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
      callerStudentId: nonEmpty(data['callerStudentId']),
      callerDept: nonEmpty(data['callerDept']),
      callerProfession: nonEmpty(data['callerProfession']),
      calleeId: data['calleeId'] as String? ?? '',
      calleeName: data['calleeName'] as String? ?? 'Member',
      calleePhotoUrl: data['calleePhotoUrl'] as String?,
      mode: modeFrom(data['mode'] as String?),
      status: statusFrom(data['status'] as String?),
      room: data['room'] as String? ?? roomFor(id),
      createdAt: DateTime.tryParse(data['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      presentedAt: DateTime.tryParse(data['presentedAt'] as String? ?? ''),
    );
  }

  String get callerStatusLabel {
    switch (status) {
      case CallStatus.ringing:
        return presentedAt == null ? 'Calling…' : 'Ringing…';
      case CallStatus.accepted:
        return 'Connecting…';
      case CallStatus.declined:
        return 'Declined';
      case CallStatus.cancelled:
        return 'Cancelled';
      case CallStatus.missed:
        return presentedAt == null ? 'Could not reach' : 'No answer';
      case CallStatus.ended:
        return 'Call ended';
      case CallStatus.busy:
        return 'Busy';
    }
  }

  Map<String, dynamic> toCreatePayload() {
    return {
      'callerId': callerId,
      'callerName': callerName,
      'callerPhotoUrl': callerPhotoUrl,
      if (nonEmpty(callerStudentId) != null) 'callerStudentId': callerStudentId,
      if (nonEmpty(callerDept) != null) 'callerDept': callerDept,
      if (nonEmpty(callerProfession) != null) 'callerProfession': callerProfession,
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

String formatCallDuration(Duration elapsed) {
  final total = elapsed.inSeconds < 0 ? 0 : elapsed.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) return '$hours:$mm:$ss';
  return '$mm:$ss';
}
