import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/call.dart';

void main() {
  test('room and identity are namespaced for Meet71', () {
    expect(CallSession.roomFor('AbCdEfGhIjKlMnOpQrSt'),
        'prarobdho-AbCdEfGhIjKlMnOpQrSt');
    expect(CallSession.identityFor('uid_abc-123'), 'prarobdho:uid_abc-123');
    expect(CallSession.identityFor('uid.with.dots'), 'prarobdho:uid_with_dots');
  });

  test('parses a ringing video call from Firestore', () {
    final call = CallSession.fromFirestore('c1', {
      'callerId': 'a',
      'callerName': 'Ada',
      'calleeId': 'b',
      'calleeName': 'Bea',
      'mode': 'video',
      'status': 'ringing',
      'room': 'prarobdho-c1',
      'createdAt': '2026-12-10T12:00:00.000Z',
    });
    expect(call.mode, CallMode.video);
    expect(call.status, CallStatus.ringing);
    expect(call.isCaller('a'), isTrue);
    expect(call.peerName('a'), 'Bea');
    expect(call.isActive, isTrue);
  });

  test('create payload is ringing and uses voice/video strings', () {
    final payload = CallSession(
      id: 'c1',
      callerId: 'a',
      callerName: 'Ada',
      calleeId: 'b',
      calleeName: 'Bea',
      mode: CallMode.voice,
      status: CallStatus.ringing,
      room: CallSession.roomFor('c1'),
      createdAt: DateTime.utc(2026, 12, 10),
    ).toCreatePayload();
    expect(payload['mode'], 'voice');
    expect(payload['status'], 'ringing');
    expect(payload['room'], 'prarobdho-c1');
  });

  test('caller facts skip empty student id, dept, and profession', () {
    final empty = CallSession.fromFirestore('c1', {
      'callerId': 'a',
      'callerName': 'Ada',
      'callerStudentId': '  ',
      'callerDept': '-',
      'callerProfession': '',
      'calleeId': 'b',
      'calleeName': 'Bea',
      'mode': 'voice',
      'status': 'ringing',
    });
    expect(empty.callerFacts, isEmpty);

    final full = CallSession.fromFirestore('c1', {
      'callerId': 'a',
      'callerName': 'Ada',
      'callerStudentId': '953016',
      'callerDept': '6',
      'callerProfession': 'Engineer',
      'calleeId': 'b',
      'calleeName': 'Bea',
      'mode': 'voice',
      'status': 'ringing',
    });
    expect(
      full.callerFacts.map((f) => '${f.label}: ${f.value}').toList(),
      ['Student ID: 953016', 'Dept: 6', 'Profession: Engineer'],
    );
  });

  test('fills missing caller facts from the member profile', () {
    final call = CallSession.fromFirestore('c1', {
      'callerId': 'a',
      'callerName': 'Ada',
      'calleeId': 'b',
      'calleeName': 'Bea',
      'mode': 'voice',
      'status': 'ringing',
    });
    expect(call.callerFacts, isEmpty);
    expect(
      call
          .factsWithProfile({
            'studentId': '953016',
            'group': '3',
            'profession': 'Doctor',
          })
          .map((f) => '${f.label}: ${f.value}')
          .toList(),
      ['Student ID: 953016', 'Dept: 3', 'Profession: Doctor'],
    );
  });

  test('dept comes from group, then student id, then department', () {
    expect(CallSession.deptFromProfile({'group': '4'}), '4');
    expect(CallSession.deptFromProfile({'studentId': '953016'}), '3');
    expect(
      CallSession.deptFromProfile({'department': 'CSE'}),
      'CSE',
    );
    expect(
      CallSession.deptFromProfile({'graduationSubject': 'Economics'}),
      'Economics',
    );
    expect(CallSession.deptFromProfile({'group': '  '}), isNull);
  });

  test('formats call duration as mm:ss and h:mm:ss', () {
    expect(formatCallDuration(Duration.zero), '00:00');
    expect(formatCallDuration(const Duration(seconds: 9)), '00:09');
    expect(formatCallDuration(const Duration(minutes: 1, seconds: 5)), '01:05');
    expect(formatCallDuration(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '1:02:03');
  });

  test('parses presentedAt and omits it from create payload', () {
    final withPresent = CallSession.fromFirestore('c1', {
      'callerId': 'a',
      'callerName': 'Ada',
      'calleeId': 'b',
      'calleeName': 'Bea',
      'mode': 'voice',
      'status': 'ringing',
      'presentedAt': '2026-12-21T12:00:00.000Z',
    });
    expect(withPresent.presentedAt, DateTime.utc(2026, 12, 21, 12));

    final payload = CallSession(
      id: 'c1',
      callerId: 'a',
      callerName: 'Ada',
      calleeId: 'b',
      calleeName: 'Bea',
      mode: CallMode.voice,
      status: CallStatus.ringing,
      room: CallSession.roomFor('c1'),
      createdAt: DateTime.utc(2026, 12, 21),
    ).toCreatePayload();
    expect(payload.containsKey('presentedAt'), isFalse);
  });

  test('callerStatusLabel uses presentedAt for ringing and missed', () {
    CallSession ringing({DateTime? presentedAt, CallStatus status = CallStatus.ringing}) {
      return CallSession(
        id: 'c1',
        callerId: 'a',
        callerName: 'Ada',
        calleeId: 'b',
        calleeName: 'Bea',
        mode: CallMode.voice,
        status: status,
        room: 'prarobdho-c1',
        createdAt: DateTime.utc(2026, 12, 21),
        presentedAt: presentedAt,
      );
    }

    expect(ringing().callerStatusLabel, 'Calling…');
    expect(
      ringing(presentedAt: DateTime.utc(2026, 12, 21, 12)).callerStatusLabel,
      'Ringing…',
    );
    expect(ringing(status: CallStatus.missed).callerStatusLabel, 'Could not reach');
    expect(
      ringing(
        status: CallStatus.missed,
        presentedAt: DateTime.utc(2026, 12, 21, 12),
      ).callerStatusLabel,
      'No answer',
    );
    expect(ringing(status: CallStatus.declined).callerStatusLabel, 'Declined');
    expect(ringing(status: CallStatus.cancelled).callerStatusLabel, 'Cancelled');
    expect(ringing(status: CallStatus.busy).callerStatusLabel, 'Busy');
    expect(ringing(status: CallStatus.ended).callerStatusLabel, 'Call ended');
  });
}
