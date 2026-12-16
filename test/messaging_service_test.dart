import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/conversation.dart';
import 'package:prarobdho95/services/messaging_service.dart';

void main() {
  test('batchCreatePayload is a batch titled Prarobdho 95', () {
    final payload = MessagingService.batchCreatePayload();
    expect(payload['type'], 'batch');
    expect(payload['title'], Conversation.batchTitle);
    expect(payload['lastText'], '');
    expect(payload['mutedBy'], isEmpty);
    expect(payload['lastReadAtBy'], isEmpty);
  });

  test('dmCreatePayload sorts memberIds and matches dmId', () {
    final payload = MessagingService.dmCreatePayload(
      selfUid: 'u2',
      otherUid: 'u1',
    );
    expect(payload['type'], 'dm');
    expect(payload['memberIds'], ['u1', 'u2']);
    expect(Conversation.dmId('u2', 'u1'), 'u1_u2');
  });

  test('messagePayload trims text', () {
    final payload = MessagingService.messagePayload(
      senderId: 'u1',
      senderName: 'Ada',
      senderPhotoUrl: 'https://example.com/a.jpg',
      text: '  hello  ',
    );
    expect(payload['senderId'], 'u1');
    expect(payload['senderName'], 'Ada');
    expect(payload['senderPhotoUrl'], 'https://example.com/a.jpg');
    expect(payload['text'], 'hello');
    expect(payload.containsKey('createdAt'), isFalse);
  });

  test('sendConversationUpdate marks the sender as read', () {
    final payload = MessagingService.sendConversationUpdate(
      senderId: 'u1',
      senderName: 'Ada',
      text: 'hi',
    );
    expect(payload['lastText'], 'hi');
    expect(payload['lastSenderName'], 'Ada');
    expect(payload.containsKey('lastReadAtBy.u1'), isTrue);
  });

  test('composeRecipients keeps approved members and honors mergedToUid', () {
    final recipients = MessagingService.composeRecipients(
      selfUid: 'u1',
      users: [
        (id: 'u1', data: {'displayName': 'Me', 'approvalStatus': 'approved'}),
        (
          id: 'dup',
          data: {
            'displayName': 'Khaled',
            'approvalStatus': 'approved',
            'mergedToUid': 'u2',
          },
        ),
        (
          id: 'pending',
          data: {'displayName': 'Wait', 'approvalStatus': 'pending'},
        ),
        (id: 'u3', data: {'displayName': 'Ada', 'approvalStatus': 'approved'}),
      ],
    );
    expect(recipients.map((e) => e.id).toList(), ['u3', 'u2']);
    expect(recipients.map((e) => e.name).toList(), ['Ada', 'Khaled']);
  });
}
