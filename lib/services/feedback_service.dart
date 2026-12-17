import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/feedback.dart';
import 'firebase_service.dart';

class FeedbackService {
  static CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseService.firestore.collection('suggestions');

  static Stream<List<FeedbackItem>> watchAll() {
    return _col.snapshots().map((snapshot) {
      return FeedbackItem.ranked(snapshot.docs.map(FeedbackItem.fromDoc));
    });
  }

  static Stream<List<FeedbackComment>> watchComments(String feedbackId) {
    return _col
        .doc(feedbackId)
        .collection('comments')
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => FeedbackComment.fromDoc(
                  doc,
                  feedbackId: feedbackId,
                ),
              )
              .toList(),
        );
  }

  static Future<void> create({
    required String text,
    String description = '',
    required FeedbackType type,
    required String authorUid,
    required String authorName,
  }) async {
    final trimmed = text.trim();
    final trimmedDescription = description.trim();
    final titleError = FeedbackItem.validateTitle(trimmed);
    if (titleError != null) {
      throw titleError;
    }
    final descriptionError = FeedbackItem.validateDescription(
      trimmedDescription,
    );
    if (descriptionError != null) {
      throw descriptionError;
    }
    await _col.add({
      'authorUid': authorUid,
      'authorName': authorName,
      'text': trimmed,
      'description': trimmedDescription,
      'type': type.wire,
      'createdAt': FieldValue.serverTimestamp(),
      'upvotedBy': <String>[],
      'status': FeedbackItem.statusTo(FeedbackStatus.open),
    });
  }

  static CollectionReference<Map<String, dynamic>> get _users =>
      FirebaseService.firestore.collection('users');

  static Future<void> toggleUpvote({
    required String feedbackId,
    required String uid,
    required List<String> currentOpenIds,
    required int voteLimit,
  }) async {
    final ref = _col.doc(feedbackId);
    final doc = await ref.get();
    if (!doc.exists) {
      throw 'Feedback not found';
    }
    final item = FeedbackItem.fromDoc(doc);
    final voted = item.isUpvotedBy(uid);
    if (!voted && !item.isOpen) {
      throw 'This feedback is already done.';
    }
    if (!voted && currentOpenIds.length >= voteLimit) {
      throw FeedbackItem.voteLimitReachedMessage(voteLimit);
    }
    final nextIds = voted
        ? currentOpenIds.where((id) => id != feedbackId).toList()
        : [...currentOpenIds.where((id) => id != feedbackId), feedbackId];
    final batch = FirebaseService.firestore.batch();
    batch.update(ref, {
      'upvotedBy': voted
          ? FieldValue.arrayRemove([uid])
          : FieldValue.arrayUnion([uid]),
    });
    batch.update(_users.doc(uid), {'feedbackUpvoteIds': nextIds});
    await batch.commit();
  }

  static void _clearVoteId(
    WriteBatch batch, {
    required String feedbackId,
    required List<String> voterUids,
  }) {
    for (final voterUid in voterUids) {
      batch.update(
        _users.doc(voterUid),
        {'feedbackUpvoteIds': FieldValue.arrayRemove([feedbackId])},
      );
    }
  }

  static Future<void> markDone({
    required String feedbackId,
    required String uid,
    required String name,
  }) async {
    final ref = _col.doc(feedbackId);
    final doc = await ref.get();
    if (!doc.exists) {
      throw 'Feedback not found';
    }
    final item = FeedbackItem.fromDoc(doc);
    final batch = FirebaseService.firestore.batch();
    batch.update(ref, {
      'status': FeedbackItem.statusTo(FeedbackStatus.done),
      'resolvedAt': FieldValue.serverTimestamp(),
      'resolvedByUid': uid,
      'resolvedByName': name,
    });
    _clearVoteId(
      batch,
      feedbackId: feedbackId,
      voterUids: item.upvotedBy,
    );
    await batch.commit();
  }

  static Future<void> addComment({
    required String feedbackId,
    required String authorUid,
    required String authorName,
    required String text,
  }) async {
    final trimmed = text.trim();
    final error = FeedbackItem.validateText(trimmed);
    if (error != null) {
      throw error;
    }
    await _col.doc(feedbackId).collection('comments').add({
      'authorUid': authorUid,
      'authorName': authorName,
      'text': trimmed,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> delete(String feedbackId) async {
    final comments = await _col.doc(feedbackId).collection('comments').get();
    final batch = FirebaseService.firestore.batch();
    for (final comment in comments.docs) {
      batch.delete(comment.reference);
    }
    batch.delete(_col.doc(feedbackId));
    await batch.commit();
  }
}
