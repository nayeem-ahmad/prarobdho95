import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_settings.dart';
import 'firebase_service.dart';

class AppSettingsService {
  static DocumentReference<Map<String, dynamic>> get docRef =>
      FirebaseService.firestore.collection('siteContent').doc('settings');

  static Stream<AppSettings> watch() {
    return docRef.snapshots().map((doc) => AppSettings.fromMap(doc.data()));
  }

  static Future<AppSettings> load() async {
    final doc = await docRef.get();
    return AppSettings.fromMap(doc.data());
  }

  static Future<void> save(AppSettings settings) {
    final data = settings.toMap();
    data['updatedAt'] = FieldValue.serverTimestamp();
    data['updatedByUid'] = FirebaseService.currentUser?.uid;
    return docRef.set(data);
  }
}
