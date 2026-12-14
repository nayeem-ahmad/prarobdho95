import 'package:cloud_firestore/cloud_firestore.dart';

class JoinRequest {
  const JoinRequest({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.studentId,
    required this.department,
    this.photoUrl,
    this.status = 'pending',
    this.matchedDirectory = false,
    this.submittedAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final String studentId;
  final String department;
  final String? photoUrl;
  final String status;
  final bool matchedDirectory;
  final DateTime? submittedAt;

  factory JoinRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return JoinRequest.fromMap(doc.id, doc.data() ?? {});
  }

  factory JoinRequest.fromMap(String uid, Map<String, dynamic> data) {
    return JoinRequest(
      uid: uid,
      email: (data['email'] as String?) ?? '',
      displayName: (data['displayName'] as String?) ?? '',
      studentId: (data['studentId'] as String?) ?? '',
      department: (data['department'] as String?) ?? '',
      photoUrl: data['photoUrl'] as String?,
      status: (data['status'] as String?) ?? 'pending',
      matchedDirectory: data['matchedDirectory'] == true,
      submittedAt: (data['submittedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'studentId': studentId,
      'department': department,
      'photoUrl': photoUrl ?? '',
      'status': status,
      'matchedDirectory': matchedDirectory,
      'submittedAt': submittedAt != null
          ? Timestamp.fromDate(submittedAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
