import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/home_content.dart';
import 'firebase_service.dart';

class HomeContentService {
  static DocumentReference<Map<String, dynamic>> get docRef =>
      FirebaseService.firestore.collection('siteContent').doc('home');

  static Stream<HomePageContent> watch() {
    return docRef.snapshots().map((doc) {
      if (!doc.exists) {
        return HomePageContent.fallback();
      }
      return HomePageContent.fromMap(doc.data());
    });
  }

  static Future<void> save(HomePageContent page) {
    final data = page.toMap();
    data['updatedAt'] = FieldValue.serverTimestamp();
    data['updatedByUid'] = FirebaseService.currentUser?.uid;
    return docRef.set(data);
  }
}
