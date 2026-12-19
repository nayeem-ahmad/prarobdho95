import 'package:cloud_firestore/cloud_firestore.dart';
import 'feed_activity.dart';
import 'poll.dart';

/// Tagged member in a post
class TaggedMember {
  final String uid;
  final String name;
  final String studentId;

  TaggedMember({
    required this.uid,
    required this.name,
    required this.studentId,
  });

  factory TaggedMember.fromMap(Map<String, dynamic> map) {
    return TaggedMember(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      studentId: map['studentId'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'studentId': studentId,
    };
  }
}

/// Model for user posts/updates
class Post {
  final String id;
  final String authorUid;
  final String authorName;
  final String? authorPhotoUrl;
  final String text;
  final String? imageUrl;
  final DateTime createdAt;
  final List<String> likedBy; // UIDs of users who liked
  final int commentsCount;
  final List<TaggedMember> taggedMembers; // List of tagged members
  final Poll? poll;
  final String? postType;
  final String? activityType;
  final String? linkedMemberUid;
  final bool hidden;

  Post({
    required this.id,
    required this.authorUid,
    required this.authorName,
    this.authorPhotoUrl,
    required this.text,
    this.imageUrl,
    required this.createdAt,
    this.likedBy = const [],
    this.commentsCount = 0,
    this.taggedMembers = const [],
    this.poll,
    this.postType,
    this.activityType,
    this.linkedMemberUid,
    this.hidden = false,
  });

  bool get isActivity => postType == FeedActivity.postType;

  bool get visibleInFeed => !hidden;

  String? get notifyUid {
    if (isActivity) {
      final linked = (linkedMemberUid ?? '').trim();
      if (linked.isEmpty || linked == FeedActivity.systemAuthorUid) {
        return null;
      }
      return linked;
    }
    return authorUid;
  }

  /// Create Post from Firestore document
  factory Post.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Post(
      id: doc.id,
      authorUid: data['authorUid'] ?? '',
      authorName: data['authorName'] ?? 'Unknown',
      authorPhotoUrl: data['authorPhotoUrl'],
      text: data['text'] ?? '',
      imageUrl: data['imageUrl'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      likedBy: List<String>.from(data['likedBy'] ?? []),
      commentsCount: data['commentsCount'] ?? 0,
      taggedMembers: (data['taggedMembers'] as List<dynamic>?)
              ?.map((m) => TaggedMember.fromMap(m as Map<String, dynamic>))
              .toList() ??
          [],
      poll: Poll.fromMap(
        data['poll'] is Map
            ? Map<String, dynamic>.from(data['poll'] as Map)
            : null,
      ),
      postType: data['postType'] as String?,
      activityType: data['activityType'] as String?,
      linkedMemberUid: data['linkedMemberUid'] as String?,
      hidden: data['hidden'] == true,
    );
  }

  /// Convert Post to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'authorUid': authorUid,
      'authorName': authorName,
      'authorPhotoUrl': authorPhotoUrl,
      'text': text,
      'imageUrl': imageUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'likedBy': likedBy,
      'commentsCount': commentsCount,
      'taggedMembers': taggedMembers.map((m) => m.toMap()).toList(),
      if (poll != null) 'poll': poll!.toMap(),
      if (postType != null) 'postType': postType,
      if (activityType != null) 'activityType': activityType,
      if (linkedMemberUid != null) 'linkedMemberUid': linkedMemberUid,
      if (hidden) 'hidden': true,
    };
  }

  /// Get like count
  int get likesCount => likedBy.length;

  /// Check if user liked this post
  bool isLikedBy(String uid) => likedBy.contains(uid);

  /// True when [createdAt] is after [now] (defaults to the current time).
  bool isScheduled([DateTime? now]) =>
      createdAt.isAfter(now ?? DateTime.now());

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

  /// Feed subtitle for a scheduled post, e.g. `Goes live 20 Dec, 9:00 AM`.
  String get scheduledSubtitle {
    final hour24 = createdAt.hour;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = createdAt.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final month = _monthAbbreviations[createdAt.month - 1];
    return 'Goes live ${createdAt.day} $month, $hour12:$minute $period';
  }

  /// Copy with method for immutable updates
  Post copyWith({
    String? id,
    String? authorUid,
    String? authorName,
    String? authorPhotoUrl,
    String? text,
    String? imageUrl,
    DateTime? createdAt,
    List<String>? likedBy,
    int? commentsCount,
    List<TaggedMember>? taggedMembers,
    Poll? poll,
    String? postType,
    String? activityType,
    String? linkedMemberUid,
    bool? hidden,
  }) {
    return Post(
      id: id ?? this.id,
      authorUid: authorUid ?? this.authorUid,
      authorName: authorName ?? this.authorName,
      authorPhotoUrl: authorPhotoUrl ?? this.authorPhotoUrl,
      text: text ?? this.text,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
      likedBy: likedBy ?? this.likedBy,
      commentsCount: commentsCount ?? this.commentsCount,
      taggedMembers: taggedMembers ?? this.taggedMembers,
      poll: poll ?? this.poll,
      postType: postType ?? this.postType,
      activityType: activityType ?? this.activityType,
      linkedMemberUid: linkedMemberUid ?? this.linkedMemberUid,
      hidden: hidden ?? this.hidden,
    );
  }

  /// Get time ago string
  String getTimeAgo() {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks${weeks == 1 ? " week" : " weeks"} ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months${months == 1 ? " month" : " months"} ago';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years${years == 1 ? " year" : " years"} ago';
    }
  }
}

class FeedPage {
  const FeedPage({
    required this.posts,
    required this.cursorId,
    required this.hasMore,
  });

  final List<Post> posts;
  final String? cursorId;
  final bool hasMore;

  static FeedPage fromQueried(List<Post> queried, int pageSize) {
    return FeedPage(
      posts: queried.where((post) => post.visibleInFeed).toList(),
      cursorId: queried.isNotEmpty ? queried.last.id : null,
      hasMore: queried.length >= pageSize,
    );
  }
}
