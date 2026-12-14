import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../constants/profile_constants.dart';
import '../models/app_notification.dart';
import '../models/join_request.dart';
import '../models/membership_access.dart';
import 'firebase_service.dart';
import 'notification_service.dart';
import 'post_service.dart';

class MembershipService {
  static FirebaseFirestore get _db => FirebaseService.firestore;

  static CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  static CollectionReference<Map<String, dynamic>> get _joinRequests =>
      _db.collection('joinRequests');

  static Stream<DocumentSnapshot<Map<String, dynamic>>> watchProfile(
    String uid,
  ) {
    return _users.doc(uid).snapshots();
  }

  static Stream<List<JoinRequest>> watchPendingRequests() {
    return _joinRequests
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(JoinRequest.fromDoc).toList(),
        );
  }

  static Stream<int> watchPendingCount() {
    return watchPendingRequests().map((requests) => requests.length);
  }

  /// Creates or links the Firestore profile after Google Auth succeeds.
  /// New Google accounts are pending until an admin approves them.
  static Future<void> ensureProfileAfterGoogleSignIn(User user) async {
    final email = user.email?.toLowerCase();
    if (email == null || email.isEmpty) {
      throw 'Google account did not provide an email address.';
    }

    final uidRef = _users.doc(user.uid);
    final uidSnap = await uidRef.get();
    if (uidSnap.exists) {
      if (MembershipAccess.isSuperAdminEmail(email)) {
        await uidRef.set({
          'email': email,
          'role': 'superadmin',
          'approvalStatus': ApprovalStatus.approved.value,
          'profileSubmitted': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      return;
    }

    final existingQuery = await _users
        .where('email', isEqualTo: email)
        .limit(1)
        .get();

    if (existingQuery.docs.isNotEmpty) {
      final existingDoc = existingQuery.docs.first;
      final existingData = Map<String, dynamic>.from(existingDoc.data());
      final skipForm = MembershipAccess.existingMemberSkipsForm(existingData);
      final superAdmin = MembershipAccess.isSuperAdminEmail(email);

      await uidRef.set({
        ...existingData,
        'email': email,
        'displayName': user.displayName ?? existingData['displayName'] ?? '',
        'photoUrl': user.photoURL ?? existingData['photoUrl'] ?? '',
        'uid': user.uid,
        'role': superAdmin
            ? 'superadmin'
            : (existingData['role'] ?? 'member'),
        'approvalStatus': superAdmin
            ? ApprovalStatus.approved.value
            : ApprovalStatus.pending.value,
        'profileSubmitted': superAdmin || skipForm,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!superAdmin && skipForm) {
        await _writeJoinRequest(
          uid: user.uid,
          email: email,
          displayName:
              user.displayName ?? existingData['displayName'] as String? ?? '',
          studentId: (existingData['studentId'] as String?) ?? '',
          department: ProfileConstants.departmentFrom(existingData) ?? '',
          photoUrl: user.photoURL ?? existingData['photoUrl'] as String?,
          matchedDirectory: true,
        );
      }
      return;
    }

    final superAdmin = MembershipAccess.isSuperAdminEmail(email);
    await uidRef.set({
      'email': email,
      'displayName': user.displayName ?? '',
      'phoneNumber': '',
      'photoUrl': user.photoURL ?? '',
      'role': superAdmin ? 'superadmin' : 'member',
      'approvalStatus': superAdmin
          ? ApprovalStatus.approved.value
          : ApprovalStatus.pending.value,
      'profileSubmitted': superAdmin,
      'uid': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> submitRegistration({
    required String uid,
    required String studentId,
    required String displayName,
    required String department,
  }) async {
    final error = MembershipAccess.validateRegistration(
      studentId: studentId,
      displayName: displayName,
      department: department,
    );
    if (error != null) {
      throw error;
    }

    final user = FirebaseService.currentUser;
    final email = user?.email?.toLowerCase() ?? '';
    final group = MembershipAccess.groupFromStudentId(studentId);
    final matched = await _directoryMatch(studentId, uid);

    await _users.doc(uid).set({
      'studentId': studentId.trim(),
      'displayName': displayName.trim(),
      'department': department,
      if (group != null) 'group': group,
      'profileSubmitted': true,
      'approvalStatus': ApprovalStatus.pending.value,
      'rejectionReason': FieldValue.delete(),
      'submittedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _writeJoinRequest(
      uid: uid,
      email: email,
      displayName: displayName.trim(),
      studentId: studentId.trim(),
      department: department,
      photoUrl: user?.photoURL,
      matchedDirectory: matched,
    );
  }

  static Future<void> approve(String uid) async {
    final admin = FirebaseService.currentUser;
    if (admin == null) {
      throw 'Sign in as an admin to approve members.';
    }

    final snap = await _users.doc(uid).get();
    final data = snap.data() ?? {};
    final name = (data['displayName'] as String?)?.trim();
    final studentId = (data['studentId'] as String?)?.trim();

    await _users.doc(uid).set({
      'approvalStatus': ApprovalStatus.approved.value,
      'profileSubmitted': true,
      'approvedAt': FieldValue.serverTimestamp(),
      'approvedByUid': admin.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _joinRequests.doc(uid).set({
      'status': 'approved',
      'resolvedAt': FieldValue.serverTimestamp(),
      'resolvedByUid': admin.uid,
    }, SetOptions(merge: true));

    await _mergeDirectoryRow(
      uid: uid,
      studentId: studentId,
    );

    try {
      await PostService.createMemberActivityPost(
        memberUid: uid,
        memberName: (name != null && name.isNotEmpty) ? name : 'A member',
        memberStudentId: studentId,
        memberPhotoUrl: data['photoUrl'] as String?,
        type: 'joined',
      );
    } catch (e) {
      print('Welcome post after approval failed: $e');
    }

    try {
      await NotificationService.sendNotification(
        title: 'Welcome to Prarobdho 95',
        body: 'An admin approved your access. You can use the portal now.',
        type: NotificationType.member,
        targetType: NotificationTargetType.individual,
        targetUserIds: [uid],
        createdByUid: admin.uid,
        createdByName: admin.displayName ?? admin.email ?? 'Admin',
        actionType: 'none',
      );
    } catch (e) {
      print('Approval notification failed: $e');
    }
  }

  static Future<void> reject(String uid, {String? reason}) async {
    final admin = FirebaseService.currentUser;
    if (admin == null) {
      throw 'Sign in as an admin to reject members.';
    }

    await _users.doc(uid).set({
      'approvalStatus': ApprovalStatus.rejected.value,
      'rejectionReason': reason?.trim() ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _joinRequests.doc(uid).set({
      'status': 'rejected',
      'rejectionReason': reason?.trim() ?? '',
      'resolvedAt': FieldValue.serverTimestamp(),
      'resolvedByUid': admin.uid,
    }, SetOptions(merge: true));

    try {
      await NotificationService.sendNotification(
        title: 'Access not approved',
        body: (reason != null && reason.trim().isNotEmpty)
            ? reason.trim()
            : 'An admin declined this request. You can update your details and submit again.',
        type: NotificationType.member,
        targetType: NotificationTargetType.individual,
        targetUserIds: [uid],
        createdByUid: admin.uid,
        createdByName: admin.displayName ?? admin.email ?? 'Admin',
        actionType: 'none',
      );
    } catch (e) {
      print('Rejection notification failed: $e');
    }
  }

  static Future<void> _writeJoinRequest({
    required String uid,
    required String email,
    required String displayName,
    required String studentId,
    required String department,
    String? photoUrl,
    required bool matchedDirectory,
  }) async {
    await _joinRequests.doc(uid).set({
      'email': email,
      'displayName': displayName,
      'studentId': studentId,
      'department': department,
      'photoUrl': photoUrl ?? '',
      'status': ApprovalStatus.pending.value,
      'matchedDirectory': matchedDirectory,
      'submittedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<bool> _directoryMatch(String studentId, String uid) async {
    final trimmed = studentId.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    final match = await _users
        .where('studentId', isEqualTo: trimmed)
        .limit(1)
        .get();
    return match.docs.any((doc) => doc.id != uid);
  }

  static Future<void> _mergeDirectoryRow({
    required String uid,
    required String? studentId,
  }) async {
    final trimmed = studentId?.trim() ?? '';
    if (trimmed.isEmpty) {
      return;
    }
    final match = await _users
        .where('studentId', isEqualTo: trimmed)
        .limit(5)
        .get();
    for (final doc in match.docs) {
      if (doc.id == uid) {
        continue;
      }
      final extra = Map<String, dynamic>.from(doc.data());
      extra.remove('approvalStatus');
      extra.remove('uid');
      extra.remove('email');
      extra.remove('role');
      extra.remove('profileSubmitted');
      extra.remove('displayName');
      extra.remove('studentId');
      extra.remove('department');
      extra.remove('mergedToUid');
      extra.remove('createdAt');
      extra['updatedAt'] = FieldValue.serverTimestamp();
      await _users.doc(uid).set(extra, SetOptions(merge: true));
      await doc.reference.update({
        'mergedToUid': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      break;
    }
  }
}
