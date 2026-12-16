import 'package:cloud_firestore/cloud_firestore.dart';

import 'conversation.dart';

class ChatMessage {
  static const maxTextLength = 2000;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    this.senderPhotoUrl,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String senderId;
  final String senderName;
  final String? senderPhotoUrl;
  final String text;
  final DateTime createdAt;

  static String? validateText(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return 'Enter a message';
    if (text.length > maxTextLength) return 'Message is too long';
    return null;
  }

  bool canDelete({
    required String uid,
    required bool isAdmin,
    required ConversationType type,
  }) {
    if (senderId == uid) return true;
    return isAdmin && type == ConversationType.batch;
  }

  factory ChatMessage.fromMap(String id, Map<String, dynamic>? data) {
    final map = data ?? {};
    return ChatMessage(
      id: id,
      senderId: (map['senderId'] as String?) ?? '',
      senderName: (map['senderName'] as String?) ?? 'Unknown',
      senderPhotoUrl: map['senderPhotoUrl'] as String?,
      text: (map['text'] as String?) ?? '',
      createdAt: _date(map['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'senderName': senderName,
      if (senderPhotoUrl != null) 'senderPhotoUrl': senderPhotoUrl,
      'text': text,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  static DateTime? _date(dynamic value) {
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    return null;
  }
}
