import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/post.dart';
import '../models/poll.dart';
import '../models/post_image_layout.dart';
import '../models/post_text_background.dart';
import '../models/comment.dart';
import '../models/feed_activity.dart';
import '../services/firebase_service.dart';
import '../services/feed_activity_service.dart';
import '../services/notification_service.dart';
import '../models/app_notification.dart';

class PostService {
  static final FirebaseFirestore _firestore = FirebaseService.firestore;

  // Collection references
  static CollectionReference get _postsCollection =>
      _firestore.collection('posts');

  static CollectionReference _commentsCollection(String postId) =>
      _postsCollection.doc(postId).collection('comments');

  /// Tag notifications fire only when the post is already live.
  static bool shouldSendTagNotifications(DateTime createdAt, {DateTime? now}) =>
      !createdAt.isAfter(now ?? DateTime.now());

  /// Create a new post
  static Future<String> createPost({
    required String text,
    String? imageUrl,
    List<String>? imageUrls,
    PostImageLayout imageLayout = PostImageLayout.auto,
    PostTextBackground? textBackground,
    required String authorUid,
    required String authorName,
    String? authorPhotoUrl,
    List<TaggedMember>? taggedMembers,
    DateTime? createdAt,
    Poll? poll,
  }) async {
    try {
      final postTime = createdAt ?? DateTime.now();
      final urls = imageUrls ??
          (imageUrl != null && imageUrl.isNotEmpty ? [imageUrl] : <String>[]);
      final post = Post(
        id: '',
        authorUid: authorUid,
        authorName: authorName,
        authorPhotoUrl: authorPhotoUrl,
        text: text,
        imageUrl: urls.isEmpty ? null : urls.first,
        imageUrls: urls,
        imageLayout: imageLayout,
        textBackground: textBackground,
        createdAt: postTime,
        likedBy: [],
        commentsCount: 0,
        taggedMembers: taggedMembers ?? [],
        poll: poll,
      );

      final docRef = await _postsCollection.add(post.toFirestore());
      print('✅ Post created: ${docRef.id}');
      
      // Send notifications to tagged members
      if (taggedMembers != null &&
          taggedMembers.isNotEmpty &&
          shouldSendTagNotifications(postTime)) {
        try {
          final taggedUids = taggedMembers.map((m) => m.uid).toList();
          await NotificationService.sendNotification(
            title: 'Tagged in Post',
            body: '$authorName tagged you in a post',
            type: NotificationType.system,
            targetType: NotificationTargetType.individual,
            targetUserIds: taggedUids,
            createdByUid: authorUid,
            createdByName: authorName,
            actionType: 'view_post',
            actionData: {'postId': docRef.id},
          );
          print('📬 Tag notifications sent to ${taggedMembers.length} members');
        } catch (notifError) {
          print('⚠️ Failed to send tag notifications: $notifError');
        }
      }
      
      return docRef.id;
    } catch (e, stackTrace) {
      print('❌ Error creating post: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get all posts stream (ordered by newest first)
  static Stream<List<Post>> getPostsStream() {
    return _postsCollection
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(DateTime.now()))
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Post.fromFirestore(doc))
            .where((post) => post.visibleInFeed)
            .toList());
  }

  /// Get paginated posts (for lazy loading)
  static Future<FeedPage> getPaginatedPosts({
    int limit = 10,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      Query query = _postsCollection
          .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(DateTime.now()))
          .orderBy('createdAt', descending: true)
          .limit(limit);

      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }

      final snapshot = await query.get();
      final queried = snapshot.docs.map((doc) => Post.fromFirestore(doc)).toList();
      return FeedPage.fromQueried(queried, limit);
    } catch (e) {
      print('❌ Error fetching paginated posts: $e');
      return const FeedPage(posts: [], cursorId: null, hasMore: false);
    }
  }

  /// Get the raw document snapshot for pagination cursor
  static Future<DocumentSnapshot?> getPostDocument(String postId) async {
    try {
      return await _postsCollection.doc(postId).get();
    } catch (e) {
      print('❌ Error fetching post document: $e');
      return null;
    }
  }

  /// Get a single post by ID
  static Future<Post?> getPostById(String postId) async {
    try {
      final doc = await _postsCollection.doc(postId).get();
      if (!doc.exists) {
        return null;
      }
      return Post.fromFirestore(doc);
    } catch (e, stackTrace) {
      print('❌ Error fetching post: $e');
      print('Stack trace: $stackTrace');
      return null;
    }
  }

  /// Get user's posts stream
  static Stream<List<Post>> getUserPostsStream(String uid) {
    return _postsCollection
        .where('authorUid', isEqualTo: uid)
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(DateTime.now()))
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Post.fromFirestore(doc))
            .toList());
  }

  /// Future-dated posts for admins, soonest first.
  static Future<List<Post>> getScheduledPosts({int limit = 50}) async {
    try {
      final snapshot = await _postsCollection
          .where('createdAt', isGreaterThan: Timestamp.fromDate(DateTime.now()))
          .orderBy('createdAt')
          .limit(limit)
          .get();
      return snapshot.docs.map((doc) => Post.fromFirestore(doc)).toList();
    } catch (e) {
      print('❌ Error fetching scheduled posts: $e');
      return [];
    }
  }

  /// Toggle like on a post
  static Future<void> toggleLike({
    required String postId,
    required String userUid,
    required String userName,
    required String postAuthorUid,
    required String postAuthorName,
  }) async {
    try {
      final postDoc = await _postsCollection.doc(postId).get();
      if (!postDoc.exists) {
        throw Exception('Post not found');
      }

      final post = Post.fromFirestore(postDoc);
      final isLiked = post.isLikedBy(userUid);

      if (isLiked) {
        // Unlike
        await _postsCollection.doc(postId).update({
          'likedBy': FieldValue.arrayRemove([userUid]),
        });
        print('👎 Post unliked: $postId');
      } else {
        // Like
        await _postsCollection.doc(postId).update({
          'likedBy': FieldValue.arrayUnion([userUid]),
        });
        print('👍 Post liked: $postId');

        final notifyUid = post.notifyUid;
        if (notifyUid != null && userUid != notifyUid) {
          try {
            await NotificationService.sendNotification(
              title: 'New Like',
              body: '$userName liked your post',
              type: NotificationType.system,
              targetType: NotificationTargetType.individual,
              targetUserIds: [notifyUid],
              createdByUid: userUid,
              createdByName: userName,
              actionType: 'view_post',
              actionData: {'postId': postId},
            );
            print('📬 Like notification sent to $postAuthorName');
          } catch (notifError) {
            print('⚠️ Failed to send like notification: $notifError');
            // Don't throw - like should still work even if notification fails
          }
        }
      }
    } catch (e, stackTrace) {
      print('❌ Error toggling like: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Add a comment to a post
  static Future<void> addComment({
    required String postId,
    required String text,
    required String authorUid,
    required String authorName,
    String? authorPhotoUrl,
    required String postAuthorUid,
    required String postAuthorName,
  }) async {
    try {
      final comment = Comment(
        id: '',
        postId: postId,
        authorUid: authorUid,
        authorName: authorName,
        authorPhotoUrl: authorPhotoUrl,
        text: text,
        createdAt: DateTime.now(),
      );

      // Add comment
      await _commentsCollection(postId).add(comment.toFirestore());

      // Increment comment count
      await _postsCollection.doc(postId).update({
        'commentsCount': FieldValue.increment(1),
      });

      print('💬 Comment added to post: $postId');

      final notifyUid = (postAuthorUid.trim().isEmpty ||
              postAuthorUid == FeedActivity.systemAuthorUid)
          ? null
          : postAuthorUid;
      if (notifyUid != null && authorUid != notifyUid) {
        try {
          await NotificationService.sendNotification(
            title: 'New Comment',
            body: '$authorName commented on your post',
            type: NotificationType.system,
            targetType: NotificationTargetType.individual,
            targetUserIds: [notifyUid],
            createdByUid: authorUid,
            createdByName: authorName,
            actionType: 'view_post',
            actionData: {'postId': postId},
          );
          print('📬 Comment notification sent to $postAuthorName');
        } catch (notifError) {
          print('⚠️ Failed to send comment notification: $notifError');
          // Don't throw - comment should still work even if notification fails
        }
      }
    } catch (e, stackTrace) {
      print('❌ Error adding comment: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get comments stream for a post
  static Stream<List<Comment>> getCommentsStream(String postId) {
    return _commentsCollection(postId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Comment.fromFirestore(doc))
            .toList());
  }

  /// Delete a post
  static Future<void> deletePost(String postId) async {
    try {
      // Delete all comments
      final commentsSnapshot = await _commentsCollection(postId).get();
      for (var doc in commentsSnapshot.docs) {
        await doc.reference.delete();
      }

      // Delete the post
      await _postsCollection.doc(postId).delete();
      print('🗑️ Post deleted: $postId');
    } catch (e, stackTrace) {
      print('❌ Error deleting post: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Update a post
  static Future<void> updatePost({
    required String postId,
    required String text,
    List<TaggedMember>? taggedMembers,
    DateTime? createdAt,
    Poll? poll,
    List<String>? imageUrls,
    PostImageLayout? imageLayout,
    PostTextBackground? textBackground,
    bool clearTextBackground = false,
  }) async {
    try {
      final updateData = <String, dynamic>{
        'text': text,
        'taggedMembers': taggedMembers?.map((m) => m.toMap()).toList() ?? [],
      };
      if (createdAt != null) {
        updateData['createdAt'] = Timestamp.fromDate(createdAt);
      }
      if (poll != null) {
        updateData['poll'] = poll.toMap();
      }
      if (imageUrls != null) {
        updateData['imageUrls'] = imageUrls;
        updateData['imageUrl'] = imageUrls.isEmpty ? null : imageUrls.first;
      }
      if (imageLayout != null) {
        updateData['imageLayout'] = imageLayout == PostImageLayout.auto
            ? FieldValue.delete()
            : imageLayout.name;
      }
      if (clearTextBackground) {
        updateData['textBackground'] = FieldValue.delete();
      } else if (textBackground != null) {
        updateData['textBackground'] = textBackground.toMap();
      }

      await _postsCollection.doc(postId).update(updateData);
      print('✏️ Post updated: $postId');
    } catch (e, stackTrace) {
      print('❌ Error updating post: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Delete a comment
  static Future<void> deleteComment({
    required String postId,
    required String commentId,
  }) async {
    try {
      await _commentsCollection(postId).doc(commentId).delete();

      // Decrement comment count
      await _postsCollection.doc(postId).update({
        'commentsCount': FieldValue.increment(-1),
      });

      print('🗑️ Comment deleted: $commentId');
    } catch (e, stackTrace) {
      print('❌ Error deleting comment: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Apply a vote (or toggle) on a poll post. Returns the updated poll.
  static Future<Poll> voteOnPoll({
    required String postId,
    required String uid,
    required String optionId,
  }) async {
    return _updatePoll(postId, (poll) => poll.vote(uid: uid, optionId: optionId));
  }

  static Future<Poll> addPollOption({
    required String postId,
    required String uid,
    required String text,
    bool authorOverride = false,
  }) async {
    return _updatePoll(
      postId,
      (poll) => poll.addOption(
        uid: uid,
        text: text,
        id: Poll.newOptionId(),
        authorOverride: authorOverride,
      ),
    );
  }

  static Future<Poll> closePoll(String postId) async {
    return _updatePoll(postId, (poll) => poll.close());
  }

  static Future<Poll> _updatePoll(
    String postId,
    Poll Function(Poll poll) transform,
  ) async {
    final ref = _postsCollection.doc(postId);
    return _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) {
        throw Exception('Post not found');
      }
      final post = Post.fromFirestore(snap);
      final poll = post.poll;
      if (poll == null) {
        throw Exception('Post has no poll');
      }
      final next = transform(poll);
      tx.update(ref, {'poll': next.toMap()});
      return next;
    });
  }

  /// Display names for voter chips; missing profiles fall back to the uid.
  static Future<List<String>> displayNamesFor(List<String> uids) async {
    if (uids.isEmpty) return const [];
    final names = <String, String>{};
    for (var i = 0; i < uids.length; i += 10) {
      final chunk = uids.sublist(i, i + 10 > uids.length ? uids.length : i + 10);
      final snapshot = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final name = (data['displayName'] ?? data['name'] ?? '') as String;
        names[doc.id] = name.trim().isEmpty ? doc.id : name.trim();
      }
    }
    return uids.map((uid) => names[uid] ?? uid).toList();
  }

  static Future<void> hidePost(String postId) {
    return _postsCollection.doc(postId).update({'hidden': true});
  }

  /// Create an automatic post for member updates or new member join
  /// [type] can be 'updated', 'joined', or 'added'
  static Future<String?> createMemberActivityPost({
    required String memberUid,
    required String memberName,
    String? memberStudentId,
    String? memberPhotoUrl,
    String? department,
    Map<String, dynamic>? before,
    Map<String, dynamic>? after,
    required String type, // 'updated', 'joined', 'added'
  }) async {
    if (type == 'joined' || type == 'added') {
      await FeedActivityService.recordJoined(
        uid: memberUid,
        name: memberName,
        department: department,
        studentId: memberStudentId,
      );
      return FeedActivity.joinedDocId(memberUid);
    }
    await FeedActivityService.recordProfileUpdate(
      uid: memberUid,
      name: memberName,
      studentId: memberStudentId,
      before: before,
      after: after ?? const {},
    );
    return null;
  }
}
