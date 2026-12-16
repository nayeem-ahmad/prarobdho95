import 'package:cloud_firestore/cloud_firestore.dart';

enum ConversationType { dm, batch }

class Conversation {
  static const batchId = 'batch';
  static const batchTitle = 'Prarobdho 95';

  const Conversation({
    required this.id,
    required this.type,
    this.title,
    this.memberIds = const [],
    this.lastText = '',
    this.lastAt,
    this.lastSenderName = '',
    this.mutedBy = const [],
    this.lastReadAtBy = const {},
  });

  final String id;
  final ConversationType type;
  final String? title;
  final List<String> memberIds;
  final String lastText;
  final DateTime? lastAt;
  final String lastSenderName;
  final List<String> mutedBy;
  final Map<String, DateTime> lastReadAtBy;

  static String dmId(String a, String b) {
    final pair = [a, b]..sort();
    return '${pair[0]}_${pair[1]}';
  }

  factory Conversation.fromMap(String id, Map<String, dynamic>? data) {
    final map = data ?? {};
    final type = map['type'] == 'batch'
        ? ConversationType.batch
        : ConversationType.dm;
    final storedTitle = (map['title'] as String?)?.trim();
    return Conversation(
      id: id,
      type: type,
      title: type == ConversationType.batch
          ? (storedTitle == null || storedTitle.isEmpty
              ? batchTitle
              : storedTitle)
          : (storedTitle == null || storedTitle.isEmpty ? null : storedTitle),
      memberIds: List<String>.from(map['memberIds'] ?? const []),
      lastText: (map['lastText'] as String?) ?? '',
      lastAt: _date(map['lastAt']),
      lastSenderName: (map['lastSenderName'] as String?) ?? '',
      mutedBy: List<String>.from(map['mutedBy'] ?? const []),
      lastReadAtBy: _readMap(map['lastReadAtBy']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type == ConversationType.batch ? 'batch' : 'dm',
      if (title != null) 'title': title,
      'memberIds': memberIds,
      'lastText': lastText,
      if (lastAt != null) 'lastAt': Timestamp.fromDate(lastAt!),
      'lastSenderName': lastSenderName,
      'mutedBy': mutedBy,
      'lastReadAtBy': {
        for (final entry in lastReadAtBy.entries)
          entry.key: Timestamp.fromDate(entry.value),
      },
    };
  }

  bool isMutedBy(String uid) => mutedBy.contains(uid);

  String? peerId(String uid) {
    if (type != ConversationType.dm) return null;
    for (final id in memberIds) {
      if (id != uid) return id;
    }
    return null;
  }

  String inboxTitle(String uid, {String? peerName}) {
    if (type == ConversationType.batch) return batchTitle;
    final name = peerName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final stored = title?.trim();
    if (stored != null && stored.isNotEmpty) return stored;
    return 'Member';
  }

  bool isUnreadFor(String uid) {
    if (isMutedBy(uid)) return false;
    if (lastText.trim().isEmpty) return false;
    final at = lastAt;
    if (at == null) return false;
    final readAt = lastReadAtBy[uid];
    if (readAt == null) return true;
    return at.isAfter(readAt);
  }

  static List<Conversation> pinBatchFirst(List<Conversation> items) {
    final batch = items.where((c) => c.type == ConversationType.batch);
    final dms = items.where((c) => c.type == ConversationType.dm).toList()
      ..sort((a, b) {
        final aAt = a.lastAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bAt = b.lastAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bAt.compareTo(aAt);
      });
    return [...batch, ...dms];
  }

  static int unreadCount(List<Conversation> items, String uid) {
    return items.where((c) => c.isUnreadFor(uid)).length;
  }

  static DateTime? _date(dynamic value) {
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    return null;
  }

  static Map<String, DateTime> _readMap(dynamic value) {
    if (value is! Map) return const {};
    final out = <String, DateTime>{};
    value.forEach((key, raw) {
      final at = _date(raw);
      if (key is String && at != null) {
        out[key] = at;
      }
    });
    return out;
  }
}
