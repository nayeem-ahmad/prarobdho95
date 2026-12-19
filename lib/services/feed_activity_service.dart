import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/profile_constants.dart';
import '../models/app_settings.dart';
import '../models/feed_activity.dart';
import '../models/post.dart';
import 'app_settings_service.dart';
import 'firebase_service.dart';

class FeedActivityService {
  static FirebaseFirestore get _db => FirebaseService.firestore;

  static CollectionReference<Map<String, dynamic>> get _posts =>
      _db.collection('posts');

  static DocumentReference<Map<String, dynamic>> get _stats =>
      _db.collection('siteContent').doc('stats');

  static Future<void> recordJoined({
    required String uid,
    required String name,
    String? department,
    String? studentId,
  }) async {
    try {
      final settings = await AppSettingsService.load();
      final dept = (department ?? '').trim();
      final counts = await _incrementStats(uid, dept);
      if (FeedActivity.enabledFor(settings, FeedActivityType.joined)) {
        await _writeJoined(
          settings: settings,
          uid: uid,
          name: name,
          department: dept,
          studentId: studentId,
        );
      }
      if (counts.counted &&
          FeedActivity.enabledFor(settings, FeedActivityType.milestone)) {
        await _writeMilestones(
          settings: settings,
          department: dept,
          total: counts.total,
          departmentCount: counts.departmentCount,
        );
      }
    } catch (e) {
      print('Feed activity joined failed: $e');
    }
  }

  static Future<void> recordPhoto({
    required String uid,
    required String name,
    String? studentId,
    String? beforeUrl,
    String? afterUrl,
  }) async {
    try {
      final settings = await AppSettingsService.load();
      if (!FeedActivity.enabledFor(settings, FeedActivityType.photo)) return;
      final first = FeedActivity.isFirstPhoto(beforeUrl, afterUrl);
      final changed = FeedActivity.isPhotoChange(beforeUrl, afterUrl);
      if (!first && !(changed && settings.activityPhotoOnUpdate)) return;

      final now = DateTime.now();
      final id = first
          ? FeedActivity.photoDocId(uid)
          : FeedActivity.photoUpdateDocId(
              uid,
              now,
              settings.activityProfileCooldownHours,
            );
      await _createActivity(
        id: id,
        type: FeedActivityType.photo,
        text: FeedActivity.photoText(name),
        linkedMemberUid: uid,
        taggedMembers: [_tag(uid, name, studentId)],
        createdAt: now,
      );
    } catch (e) {
      print('Feed activity photo failed: $e');
    }
  }

  static Future<void> recordProfileUpdate({
    required String uid,
    required String name,
    String? studentId,
    required Map<String, dynamic>? before,
    required Map<String, dynamic> after,
  }) async {
    try {
      final settings = await AppSettingsService.load();
      if (!FeedActivity.enabledFor(settings, FeedActivityType.updated)) return;
      if (!FeedActivity.isMeaningfulProfileChange(before, after)) return;

      final now = DateTime.now();
      await _createActivity(
        id: FeedActivity.updatedDocId(
          uid,
          now,
          settings.activityProfileCooldownHours,
        ),
        type: FeedActivityType.updated,
        text: FeedActivity.updatedText(name),
        linkedMemberUid: uid,
        taggedMembers: [_tag(uid, name, studentId)],
        createdAt: now,
      );
    } catch (e) {
      print('Feed activity profile update failed: $e');
    }
  }

  static TaggedMember _tag(String uid, String name, String? studentId) {
    return TaggedMember(
      uid: uid,
      name: FeedActivity.publicName(name),
      studentId: studentId ?? '',
    );
  }

  static Map<String, dynamic> _payload({
    required FeedActivityType type,
    required String text,
    required String linkedMemberUid,
    required List<TaggedMember> taggedMembers,
    required DateTime createdAt,
  }) {
    return {
      'authorUid': FeedActivity.systemAuthorUid,
      'authorName': FeedActivity.systemAuthorName,
      'authorPhotoUrl': null,
      'text': text,
      'imageUrl': null,
      'createdAt': Timestamp.fromDate(createdAt),
      'likedBy': <String>[],
      'commentsCount': 0,
      'taggedMembers': taggedMembers.map((m) => m.toMap()).toList(),
      'postType': FeedActivity.postType,
      'activityType': type.name,
      'linkedMemberUid': linkedMemberUid,
      'hidden': false,
    };
  }

  static Future<void> _createActivity({
    required String id,
    required FeedActivityType type,
    required String text,
    required String linkedMemberUid,
    required List<TaggedMember> taggedMembers,
    required DateTime createdAt,
  }) async {
    final ref = _posts.doc(id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (snap.exists) return;
      tx.set(
        ref,
        _payload(
          type: type,
          text: text,
          linkedMemberUid: linkedMemberUid,
          taggedMembers: taggedMembers,
          createdAt: createdAt,
        ),
      );
    });
  }

  static Future<void> _writeJoined({
    required AppSettings settings,
    required String uid,
    required String name,
    required String department,
    String? studentId,
  }) async {
    final now = DateTime.now();
    final member = _tag(uid, name, studentId);
    if (!settings.activityNewMemberGrouped) {
      await _createActivity(
        id: FeedActivity.joinedDocId(uid),
        type: FeedActivityType.joined,
        text: FeedActivity.joinedText(name: name, department: department),
        linkedMemberUid: uid,
        taggedMembers: [member],
        createdAt: now,
      );
      return;
    }

    final id = FeedActivity.joinedGroupDocId(
      now,
      settings.activityGroupWindowHours,
    );
    await _db.runTransaction((tx) async {
      final ref = _posts.doc(id);
      final snap = await tx.get(ref);
      if (!snap.exists) {
        tx.set(
          ref,
          _payload(
            type: FeedActivityType.joined,
            text: FeedActivity.joinedText(name: name, department: department),
            linkedMemberUid: uid,
            taggedMembers: [member],
            createdAt: now,
          ),
        );
        return;
      }
      final data = snap.data() ?? {};
      final existing = (data['taggedMembers'] as List<dynamic>? ?? [])
          .map((item) => TaggedMember.fromMap(Map<String, dynamic>.from(item as Map)))
          .toList();
      if (existing.any((item) => item.uid == uid)) return;
      existing.add(member);
      tx.update(ref, {
        'text': FeedActivity.groupedJoinedText(
          existing.map((item) => item.name).toList(),
        ),
        'taggedMembers': existing.map((item) => item.toMap()).toList(),
        'createdAt': Timestamp.fromDate(now),
      });
    });
  }

  static Future<int> _seedApprovedCount() async {
    try {
      final snapshot = await _db
          .collection('users')
          .where('approvalStatus', isEqualTo: 'approved')
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      print('Feed activity stats seed failed: $e');
      return 0;
    }
  }

  static Future<({int total, int departmentCount, bool counted})>
      _incrementStats(String uid, String department) async {
    final statsSnap = await _stats.get();
    final statsData = statsSnap.data() ?? {};
    final needsSeed = !statsData.containsKey('approvedMemberCount');
    final seedTotal = needsSeed ? await _seedApprovedCount() : 0;

    return _db.runTransaction((tx) async {
      final userRef = _db.collection('users').doc(uid);
      final userSnap = await tx.get(userRef);
      final userData = userSnap.data() ?? {};
      final snap = await tx.get(_stats);
      final data = snap.data() ?? {};
      final counts = Map<String, dynamic>.from(
        data['departmentCounts'] as Map? ?? {},
      );
      final deptCount = department.isEmpty
          ? 0
          : (counts[department] as num?)?.toInt() ?? 0;

      if (userData['feedJoinedCounted'] == true) {
        return (
          total: (data['approvedMemberCount'] as num?)?.toInt() ?? 0,
          departmentCount: deptCount,
          counted: false,
        );
      }

      tx.set(userRef, {
        'feedJoinedCounted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final currentTotal = data.containsKey('approvedMemberCount')
          ? (data['approvedMemberCount'] as num?)?.toInt() ?? 0
          : seedTotal;
      final next = data.containsKey('approvedMemberCount')
          ? FeedActivity.statsAfterIncrement(
              currentTotal: currentTotal,
              currentDepartmentCount: deptCount,
              department: department,
            )
          : (
              total: currentTotal < 1 ? 1 : currentTotal,
              departmentCount: department.isEmpty ? 0 : deptCount + 1,
            );
      if (department.isNotEmpty) {
        counts[department] = next.departmentCount;
      }
      tx.set(_stats, {
        'approvedMemberCount': next.total,
        'departmentCounts': counts,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return (
        total: next.total,
        departmentCount: next.departmentCount,
        counted: true,
      );
    });
  }

  static Future<void> _writeMilestones({
    required AppSettings settings,
    required String department,
    required int total,
    required int departmentCount,
  }) async {
    final now = DateTime.now();
    if (FeedActivity.isMilestone(total, settings.activityMilestoneTotalStep)) {
      await _createActivity(
        id: FeedActivity.milestoneTotalDocId(total),
        type: FeedActivityType.milestone,
        text: FeedActivity.milestoneTotalText(total),
        linkedMemberUid: '',
        taggedMembers: const [],
        createdAt: now,
      );
    }
    if (department.isNotEmpty &&
        FeedActivity.isMilestone(
          departmentCount,
          settings.activityMilestoneDeptStep,
        )) {
      await _createActivity(
        id: FeedActivity.milestoneDeptDocId(department, departmentCount),
        type: FeedActivityType.milestone,
        text: FeedActivity.milestoneDeptText(department, departmentCount),
        linkedMemberUid: '',
        taggedMembers: const [],
        createdAt: now,
      );
    }
  }

  static String departmentOf(Map<String, dynamic>? data) =>
      ProfileConstants.departmentFrom(data) ?? '';
}
