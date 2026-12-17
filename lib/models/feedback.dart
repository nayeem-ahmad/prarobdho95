import 'package:cloud_firestore/cloud_firestore.dart';

enum FeedbackStatus { open, done }

enum FeedbackType {
  bugFix,
  improvement,
  featureRequest,
  other;

  String get wire {
    switch (this) {
      case FeedbackType.bugFix:
        return 'bugFix';
      case FeedbackType.improvement:
        return 'improvement';
      case FeedbackType.featureRequest:
        return 'featureRequest';
      case FeedbackType.other:
        return 'other';
    }
  }

  String get label {
    switch (this) {
      case FeedbackType.bugFix:
        return 'Bug Fix Request';
      case FeedbackType.improvement:
        return 'Improvement Suggestion';
      case FeedbackType.featureRequest:
        return 'New Feature Request';
      case FeedbackType.other:
        return 'Other';
    }
  }

  static FeedbackType from(String? value) {
    switch (value) {
      case 'bugFix':
        return FeedbackType.bugFix;
      case 'featureRequest':
        return FeedbackType.featureRequest;
      case 'other':
        return FeedbackType.other;
      default:
        return FeedbackType.improvement;
    }
  }
}

class FeedbackItem {
  const FeedbackItem({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.text,
    required this.createdAt,
    this.description = '',
    this.type = FeedbackType.improvement,
    this.upvotedBy = const [],
    this.status = FeedbackStatus.open,
    this.resolvedAt,
    this.resolvedByUid,
    this.resolvedByName,
  });

  static const titleMaxLength = 120;
  static const descriptionMaxLength = 4000;

  final String id;
  final String authorUid;
  final String authorName;
  final String text;
  final String description;
  final FeedbackType type;
  final DateTime createdAt;
  final List<String> upvotedBy;
  final FeedbackStatus status;
  final DateTime? resolvedAt;
  final String? resolvedByUid;
  final String? resolvedByName;

  bool get isOpen => status == FeedbackStatus.open;
  bool get isDone => status == FeedbackStatus.done;
  bool get hasDescription => description.trim().isNotEmpty;
  int get upvoteCount => upvotedBy.length;

  bool isUpvotedBy(String uid) => upvotedBy.contains(uid);

  static List<String> openUpvoteIds(String uid, Iterable<FeedbackItem> items) {
    return items
        .where((item) => item.isOpen && item.isUpvotedBy(uid))
        .map((item) => item.id)
        .toList();
  }

  static bool canAddUpvote({
    required String uid,
    required String feedbackId,
    required Iterable<FeedbackItem> items,
    required int limit,
  }) {
    FeedbackItem? target;
    for (final item in items) {
      if (item.id == feedbackId) {
        target = item;
        break;
      }
    }
    if (target == null) {
      return false;
    }
    if (target.isUpvotedBy(uid)) {
      return true;
    }
    if (!target.isOpen) {
      return false;
    }
    return openUpvoteIds(uid, items).length < limit;
  }

  static String votesUsedLabel({required int used, required int limit}) {
    return '$used of $limit votes used';
  }

  static String voteLimitReachedMessage(int limit) {
    return "You've used your $limit votes. Remove one to vote for this.";
  }

  bool canDelete({required String uid, required bool isAdmin}) {
    if (isAdmin) {
      return true;
    }
    return isOpen && authorUid == uid;
  }

  static FeedbackStatus statusFrom(String? value) {
    return value == 'done' ? FeedbackStatus.done : FeedbackStatus.open;
  }

  static String statusTo(FeedbackStatus status) {
    return status == FeedbackStatus.done ? 'done' : 'open';
  }

  static String? validateText(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Enter your feedback';
    }
    if (text.length > 1000) {
      return 'Keep it under 1000 characters';
    }
    return null;
  }

  static String? validateTitle(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Enter a title';
    }
    if (text.length > titleMaxLength) {
      return 'Keep the title under $titleMaxLength characters';
    }
    return null;
  }

  static String? validateDescription(String? value) {
    final text = value?.trim() ?? '';
    if (text.length > descriptionMaxLength) {
      return 'Keep the description under $descriptionMaxLength characters';
    }
    return null;
  }

  static List<FeedbackItem> ranked(Iterable<FeedbackItem> items) {
    final copy = List<FeedbackItem>.from(items);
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

  factory FeedbackItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return FeedbackItem.fromMap(doc.id, doc.data() ?? {});
  }

  factory FeedbackItem.fromMap(String id, Map<String, dynamic> data) {
    return FeedbackItem(
      id: id,
      authorUid: (data['authorUid'] as String?) ?? '',
      authorName: (data['authorName'] as String?) ?? 'Unknown',
      text: (data['text'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      type: FeedbackType.from(data['type'] as String?),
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
      'description': description,
      'type': type.wire,
      'createdAt': Timestamp.fromDate(createdAt),
      'upvotedBy': upvotedBy,
      'status': statusTo(status),
      if (resolvedAt != null) 'resolvedAt': Timestamp.fromDate(resolvedAt!),
      if (resolvedByUid != null) 'resolvedByUid': resolvedByUid,
      if (resolvedByName != null) 'resolvedByName': resolvedByName,
    };
  }
}

class FeedbackComment {
  const FeedbackComment({
    required this.id,
    required this.feedbackId,
    required this.authorUid,
    required this.authorName,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String feedbackId;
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

  factory FeedbackComment.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required String feedbackId,
  }) {
    final data = doc.data() ?? {};
    return FeedbackComment(
      id: doc.id,
      feedbackId: feedbackId,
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
