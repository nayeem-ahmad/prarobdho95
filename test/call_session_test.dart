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
}
