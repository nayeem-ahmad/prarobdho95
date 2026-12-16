import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/chat_message.dart';
import 'package:prarobdho95/models/conversation.dart';

void main() {
  test('dmId is order-independent and sorts uids', () {
    expect(Conversation.dmId('b', 'a'), 'a_b');
    expect(Conversation.dmId('b', 'a'), Conversation.dmId('a', 'b'));
  });

  test('fromMap batch uses Prarobdho 95 title', () {
    final conversation = Conversation.fromMap('batch', {'type': 'batch'});
    expect(conversation.type, ConversationType.batch);
    expect(conversation.title, Conversation.batchTitle);
    expect(conversation.id, Conversation.batchId);
  });

  test('fromMap dm keeps type', () {
    final conversation = Conversation.fromMap('u1_u2', {
      'type': 'dm',
      'memberIds': ['u2', 'u1'],
    });
    expect(conversation.type, ConversationType.dm);
    expect(conversation.memberIds, ['u2', 'u1']);
  });

  test('unread is never-read text, then read after lastReadAt, muted skips', () {
    final lastAt = DateTime(2026, 12, 16, 12);
    final unread = Conversation.fromMap('c1', {
      'type': 'dm',
      'lastText': 'hi',
      'lastAt': lastAt,
    });
    expect(unread.isUnreadFor('u1'), isTrue);

    final read = Conversation.fromMap('c1', {
      'type': 'dm',
      'lastText': 'hi',
      'lastAt': lastAt,
      'lastReadAtBy': {'u1': lastAt},
    });
    expect(read.isUnreadFor('u1'), isFalse);

    final muted = Conversation.fromMap('batch', {
      'type': 'batch',
      'lastText': 'hi',
      'lastAt': lastAt,
      'mutedBy': ['u1'],
    });
    expect(muted.isUnreadFor('u1'), isFalse);
  });

  test('pinBatchFirst keeps batch above a newer DM', () {
    final batch = Conversation.fromMap('batch', {
      'type': 'batch',
      'lastText': 'old',
      'lastAt': DateTime(2026, 1, 1),
    });
    final dm = Conversation.fromMap('a_b', {
      'type': 'dm',
      'lastText': 'new',
      'lastAt': DateTime(2026, 12, 16),
      'title': 'Khaled',
    });
    expect(Conversation.pinBatchFirst([dm, batch]).first.id, 'batch');
    expect(Conversation.pinBatchFirst([dm, batch]).last.id, 'a_b');
  });

  test('unreadCount skips muted batch and counts unread DM', () {
    final lastAt = DateTime(2026, 12, 16);
    final items = [
      Conversation.fromMap('batch', {
        'type': 'batch',
        'lastText': 'hi',
        'lastAt': lastAt,
        'mutedBy': ['u1'],
      }),
      Conversation.fromMap('a_b', {
        'type': 'dm',
        'lastText': 'yo',
        'lastAt': lastAt,
      }),
    ];
    expect(Conversation.unreadCount(items, 'u1'), 1);
  });

  test('validateText trims, rejects empty and overlong', () {
    expect(ChatMessage.validateText('  '), 'Enter a message');
    expect(ChatMessage.validateText('a' * 2001), 'Message is too long');
    expect(ChatMessage.validateText('hello'), isNull);
  });

  test('canDelete own or admin on batch, not admin on others DM', () {
    final mine = ChatMessage(
      id: 'm1',
      senderId: 'u1',
      senderName: 'Ada',
      text: 'hi',
      createdAt: DateTime(2026, 12, 16),
    );
    final theirs = ChatMessage(
      id: 'm2',
      senderId: 'u2',
      senderName: 'Bob',
      text: 'yo',
      createdAt: DateTime(2026, 12, 16),
    );
    expect(
      mine.canDelete(uid: 'u1', isAdmin: false, type: ConversationType.dm),
      isTrue,
    );
    expect(
      theirs.canDelete(uid: 'u1', isAdmin: false, type: ConversationType.batch),
      isFalse,
    );
    expect(
      theirs.canDelete(uid: 'u1', isAdmin: true, type: ConversationType.batch),
      isTrue,
    );
    expect(
      theirs.canDelete(uid: 'u1', isAdmin: true, type: ConversationType.dm),
      isFalse,
    );
  });

  test('inboxTitle uses the peer name for a DM', () {
    final dm = Conversation.fromMap('u1_u2', {
      'type': 'dm',
      'memberIds': ['u1', 'u2'],
    });
    expect(dm.peerId('u1'), 'u2');
    expect(dm.inboxTitle('u1', peerName: 'Khaled'), 'Khaled');
    expect(dm.inboxTitle('u1'), 'Member');
    expect(
      Conversation.fromMap('batch', {'type': 'batch'}).inboxTitle('u1'),
      Conversation.batchTitle,
    );
  });
}
