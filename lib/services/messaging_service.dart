import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../models/membership_access.dart';
import '../utils/directory_columns.dart';
import 'firebase_service.dart';

class MessagingService {
  static CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseService.firestore.collection('conversations');

  static Map<String, dynamic> batchCreatePayload() {
    return {
      'type': 'batch',
      'title': Conversation.batchTitle,
      'lastText': '',
      'lastSenderName': '',
      'mutedBy': <String>[],
      'lastReadAtBy': <String, dynamic>{},
    };
  }

  static Map<String, dynamic> dmCreatePayload({
    required String selfUid,
    required String otherUid,
  }) {
    final memberIds = [selfUid, otherUid]..sort();
    return {
      'type': 'dm',
      'memberIds': memberIds,
      'lastText': '',
      'lastSenderName': '',
      'mutedBy': <String>[],
      'lastReadAtBy': <String, dynamic>{},
    };
  }

  static Map<String, dynamic> sendConversationUpdate({
    required String senderId,
    required String senderName,
    required String text,
  }) {
    return {
      'lastText': text.trim(),
      'lastAt': FieldValue.serverTimestamp(),
      'lastSenderName': senderName,
      'lastReadAtBy.$senderId': FieldValue.serverTimestamp(),
    };
  }

  static List<({String id, String name})> composeRecipients({
    required String selfUid,
    required List<({String id, Map<String, dynamic> data})> users,
  }) {
    final seen = <String>{};
    final out = <({String id, String name})>[];
    for (final user in users) {
      if (!MembershipAccess.isVisibleInDirectory(user.data)) continue;
      final id = DirectoryColumns.callTargetId(user.id, user.data);
      if (id.isEmpty || id == selfUid || seen.contains(id)) continue;
      seen.add(id);
      final name = (user.data['displayName'] as String?)?.trim() ?? '';
      out.add((id: id, name: name.isEmpty ? 'Member' : name));
    }
    out.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return out;
  }

  static Map<String, dynamic> messagePayload({
    required String senderId,
    required String senderName,
    String? senderPhotoUrl,
    required String text,
  }) {
    return {
      'senderId': senderId,
      'senderName': senderName,
      if (senderPhotoUrl != null) 'senderPhotoUrl': senderPhotoUrl,
      'text': text.trim(),
    };
  }

  static Future<void> ensureBatch() async {
    final ref = _col.doc(Conversation.batchId);
    final existing = await ref.get();
    if (existing.exists) return;
    await ref.set({
      ...batchCreatePayload(),
      'lastAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<String> ensureDm({
    required String selfUid,
    required String otherUid,
  }) async {
    final id = Conversation.dmId(selfUid, otherUid);
    final ref = _col.doc(id);
    try {
      final existing = await ref.get();
      if (existing.exists) return id;
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
    }
    try {
      await ref.set({
        ...dmCreatePayload(selfUid: selfUid, otherUid: otherUid),
        'lastAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
    }
    return id;
  }

  static Stream<List<Conversation>> watchInbox(String uid) {
    final controller = StreamController<List<Conversation>>();
    Conversation? batch;
    var dms = <Conversation>[];

    void emit() {
      if (controller.isClosed) return;
      controller.add(
        Conversation.pinBatchFirst([
          if (batch != null) batch!,
          ...dms,
        ]),
      );
    }

    final subs = <StreamSubscription>[
      _col.doc(Conversation.batchId).snapshots().listen((doc) {
        final data = doc.data();
        batch = Conversation.fromMap(
          Conversation.batchId,
          data ?? {'type': 'batch'},
        );
        emit();
      }),
      _col
          .where('memberIds', arrayContains: uid)
          .orderBy('lastAt', descending: true)
          .snapshots()
          .listen((snapshot) {
        dms = snapshot.docs
            .map((doc) => Conversation.fromMap(doc.id, doc.data()))
            .where((c) => c.type == ConversationType.dm)
            .toList();
        emit();
      }),
    ];

    controller.onCancel = () async {
      for (final sub in subs) {
        await sub.cancel();
      }
    };
    return controller.stream;
  }

  static Stream<List<ChatMessage>> watchMessages(
    String conversationId, {
    int limit = 50,
  }) {
    return _col
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ChatMessage.fromMap(doc.id, doc.data()))
              .toList()
              .reversed
              .toList(),
        );
  }

  static Future<void> send({
    required String conversationId,
    required String senderId,
    required String senderName,
    String? senderPhotoUrl,
    required String text,
  }) async {
    final error = ChatMessage.validateText(text);
    if (error != null) {
      throw StateError(error);
    }
    final trimmed = text.trim();
    final batch = FirebaseService.firestore.batch();
    final messageRef = _col.doc(conversationId).collection('messages').doc();
    batch.set(messageRef, {
      ...messagePayload(
        senderId: senderId,
        senderName: senderName,
        senderPhotoUrl: senderPhotoUrl,
        text: trimmed,
      ),
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(
      _col.doc(conversationId),
      sendConversationUpdate(
        senderId: senderId,
        senderName: senderName,
        text: trimmed,
      ),
    );
    await batch.commit();
  }

  static Future<void> markRead(String conversationId, String uid) async {
    await _col.doc(conversationId).update({
      'lastReadAtBy.$uid': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> setMuted({
    required String conversationId,
    required String uid,
    required bool muted,
  }) async {
    await _col.doc(conversationId).update({
      'mutedBy': muted
          ? FieldValue.arrayUnion([uid])
          : FieldValue.arrayRemove([uid]),
    });
  }
}
