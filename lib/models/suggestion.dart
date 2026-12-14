import 'package:cloud_firestore/cloud_firestore.dart';

enum SuggestionStatus { open, done }

class Suggestion {
  const Suggestion({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.text,
    required this.createdAt,
    this.upvotedBy = const [],
    this.status = SuggestionStatus.open,
    this.resolvedAt,
    this.resolvedByUid,
    this.resolvedByName,
  });

  final String id;
  final String authorUid;
  final String authorName;
  final String text;
  final DateTime createdAt;
  final List<String> upvotedBy;
  final SuggestionStatus status;
  final DateTime? resolvedAt;
  final String? resolvedByUid;
  final String? resolvedByName;

  bool get isOpen => status == SuggestionStatus.open;
  bool get isDone => status == SuggestionStatus.done;
  int get upvoteCount => upvotedBy.length;

  bool isUpvotedBy(String uid) => upvotedBy.contains(uid);

  bool canDelete({required String uid, required bool isAdmin}) {
    if (isAdmin) {
      return true;
    }
    return isOpen && authorUid == uid;
  }

  static SuggestionStatus statusFrom(String? value) {
    return value == 'done' ? SuggestionStatus.done : SuggestionStatus.open;
  }

  static String statusTo(SuggestionStatus status) {
    return status == SuggestionStatus.done ? 'done' : 'open';
  }

  static String? validateText(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Enter a suggestion';
    }
    if (text.length > 1000) {
      return 'Keep it under 1000 characters';
    }
    return null;
  }

  static List<Suggestion> ranked(Iterable<Suggestion> items) {
    final copy = List<Suggestion>.from(items);
    copy.sort((a, b) {
      if (a.isOpen != b.isOpen) {
        return a.isOpen ? -1 : 1;
      }
      final votes = b.upvoteCount.compareTo(a.upvoteCount);
      if (votes != 0) {
        return votes;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return copy;
  }

  factory Suggestion.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Suggestion.fromMap(doc.id, doc.data() ?? {});
  }

  factory Suggestion.fromMap(String id, Map<String, dynamic> data) {
    return Suggestion(
      id: id,
      authorUid: (data['authorUid'] as String?) ?? '',
      authorName: (data['authorName'] as String?) ?? 'Unknown',
      text: (data['text'] as String?) ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      upvotedBy: List<String>.from(data['upvotedBy'] ?? const []),
      status: statusFrom(data['status'] as String?),
      resolvedAt: (data['resolvedAt'] as Timestamp?)?.toDate(),
      resolvedByUid: data['resolvedByUid'] as String?,
      resolvedByName: data['resolvedByName'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'authorUid': authorUid,
      'authorName': authorName,
      'text': text,
      'createdAt': Timestamp.fromDate(createdAt),
      'upvotedBy': upvotedBy,
      'status': statusTo(status),
      if (resolvedAt != null) 'resolvedAt': Timestamp.fromDate(resolvedAt!),
      if (resolvedByUid != null) 'resolvedByUid': resolvedByUid,
      if (resolvedByName != null) 'resolvedByName': resolvedByName,
    };
  }
}

class SuggestionComment {
  const SuggestionComment({
    required this.id,
    required this.suggestionId,
    required this.authorUid,
    required this.authorName,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String suggestionId;
  final String authorUid;
  final String authorName;
  final String text;
  final DateTime createdAt;

  static const _monthAbbreviations = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String get formattedDateTime {
    final hour24 = createdAt.hour;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = createdAt.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final month = _monthAbbreviations[createdAt.month - 1];
    return '${createdAt.day} $month, $hour12:$minute $period';
  }

  String get displayLine => '$authorName · $formattedDateTime';

  factory SuggestionComment.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required String suggestionId,
  }) {
    final data = doc.data() ?? {};
    return SuggestionComment(
      id: doc.id,
      suggestionId: suggestionId,
      authorUid: (data['authorUid'] as String?) ?? '',
      authorName: (data['authorName'] as String?) ?? 'Unknown',
      text: (data['text'] as String?) ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'authorUid': authorUid,
      'authorName': authorName,
      'text': text,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
