import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/suggestion.dart';
import 'firebase_service.dart';

class SuggestionService {
  static CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseService.firestore.collection('suggestions');

  static Stream<List<Suggestion>> watchAll() {
    return _col.snapshots().map((snapshot) {
      return Suggestion.ranked(snapshot.docs.map(Suggestion.fromDoc));
    });
  }

  static Stream<List<SuggestionComment>> watchComments(String suggestionId) {
    return _col
        .doc(suggestionId)
        .collection('comments')
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => SuggestionComment.fromDoc(
                  doc,
                  suggestionId: suggestionId,
                ),
              )
              .toList(),
        );
  }

  static Future<void> create({
    required String text,
    required String authorUid,
    required String authorName,
  }) async {
    final trimmed = text.trim();
    final error = Suggestion.validateText(trimmed);
    if (error != null) {
      throw error;
    }
    await _col.add({
      'authorUid': authorUid,
      'authorName': authorName,
      'text': trimmed,
      'createdAt': FieldValue.serverTimestamp(),
      'upvotedBy': <String>[],
      'status': Suggestion.statusTo(SuggestionStatus.open),
    });
  }

  static Future<void> toggleUpvote({
    required String suggestionId,
    required String uid,
  }) async {
    final ref = _col.doc(suggestionId);
    final doc = await ref.get();
    if (!doc.exists) {
      throw 'Suggestion not found';
    }
    final item = Suggestion.fromDoc(doc);
    await ref.update({
      'upvotedBy': item.isUpvotedBy(uid)
          ? FieldValue.arrayRemove([uid])
          : FieldValue.arrayUnion([uid]),
    });
  }

  static Future<void> markDone({
    required String suggestionId,
    required String uid,
    required String name,
  }) async {
    await _col.doc(suggestionId).update({
      'status': Suggestion.statusTo(SuggestionStatus.done),
      'resolvedAt': FieldValue.serverTimestamp(),
      'resolvedByUid': uid,
      'resolvedByName': name,
    });
  }

  static Future<void> addComment({
    required String suggestionId,
    required String authorUid,
    required String authorName,
    required String text,
  }) async {
    final trimmed = text.trim();
    final error = Suggestion.validateText(trimmed);
    if (error != null) {
      throw error;
    }
    await _col.doc(suggestionId).collection('comments').add({
      'authorUid': authorUid,
      'authorName': authorName,
      'text': trimmed,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> delete(String suggestionId) async {
    final comments = await _col.doc(suggestionId).collection('comments').get();
    final batch = FirebaseService.firestore.batch();
    for (final doc in comments.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_col.doc(suggestionId));
    await batch.commit();
  }
}
