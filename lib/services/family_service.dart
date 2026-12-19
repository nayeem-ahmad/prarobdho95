import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/family_info.dart';
import 'firebase_service.dart';

class FamilyService {
  static CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseService.firestore.collection(FamilyInfo.collection);

  static Future<FamilyInfo> get(String uid) async {
    try {
      final doc = await _col.doc(uid).get();
      return FamilyInfo.fromMap(uid, doc.data(), exists: doc.exists);
    } catch (_) {
      return FamilyInfo(uid: uid);
    }
  }

  static Stream<FamilyInfo> watch(String uid) {
    return _col.doc(uid).snapshots().map(
          (doc) => FamilyInfo.fromMap(uid, doc.data(), exists: doc.exists),
        );
  }

  static Future<void> save({
    required String uid,
    required FamilyInfo family,
    String? updatedBy,
  }) async {
    final data = family.toMap();
    data['updatedAt'] = FieldValue.serverTimestamp();
    if (updatedBy != null && updatedBy.isNotEmpty) {
      data['updatedBy'] = updatedBy;
    }
    await _col.doc(uid).set(data);
  }
}
