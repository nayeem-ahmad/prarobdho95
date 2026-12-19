import 'app_settings.dart';

enum FeedActivityType { joined, photo, updated, milestone }

class FeedActivity {
  static const postType = 'member_activity';
  static const systemAuthorUid = 'system';
  static const systemAuthorName = 'Prarobdho 95';

  static const meaningfulFields = [
    'professionalDetails',
    'profession',
    'company',
    'country',
    'currentDistrict',
  ];

  static final _phoneDigits = RegExp(r'\d{8,}');

  static String publicName(String? name) {
    final t = (name ?? '').trim();
    if (t.isEmpty || t.contains('@') || _phoneDigits.hasMatch(t)) {
      return 'A member';
    }
    return t;
  }

  static bool textLooksPrivate(String text) {
    return text.contains('@') || _phoneDigits.hasMatch(text);
  }

  static String joinedText({required String name, String? department}) {
    final n = publicName(name);
    final dept = (department ?? '').trim();
    if (dept.isEmpty) return 'Welcome $n to Prarobdho 95!';
    return 'Welcome $n ($dept) to Prarobdho 95!';
  }

  static String groupedJoinedText(List<String> names) {
    final cleaned = names.map(publicName).toList();
    if (cleaned.isEmpty) return joinedText(name: 'A member');
    if (cleaned.length == 1) return joinedText(name: cleaned.first);
    if (cleaned.length == 2) {
      return 'Welcome ${cleaned[0]} and ${cleaned[1]} who joined today!';
    }
    final others = cleaned.length - 2;
    return 'Welcome ${cleaned[0]}, ${cleaned[1]}, and $others others who joined today!';
  }

  static String photoText(String name) =>
      '${publicName(name)} added a profile photo.';

  static String updatedText(String name) =>
      '${publicName(name)} updated their profile.';

  static String milestoneTotalText(int count) =>
      'Prarobdho 95 just reached $count members!';

  static String milestoneDeptText(String department, int count) =>
      '$department just crossed $count members on the portal!';

  static int windowBucket(DateTime now, int hours) {
    final window = hours < 1 ? 1 : hours;
    return now.toUtc().millisecondsSinceEpoch ~/ (window * 3600 * 1000);
  }

  static String joinedDocId(String uid) => 'activity_joined_$uid';

  static String joinedGroupDocId(DateTime now, int windowHours) =>
      'activity_joined_group_${windowBucket(now, windowHours)}';

  static String photoDocId(String uid) => 'activity_photo_$uid';

  static String photoUpdateDocId(
    String uid,
    DateTime now,
    int cooldownHours,
  ) =>
      'activity_photo_${uid}_${windowBucket(now, cooldownHours)}';

  static String updatedDocId(
    String uid,
    DateTime now,
    int cooldownHours,
  ) =>
      'activity_updated_${uid}_${windowBucket(now, cooldownHours)}';

  static String milestoneTotalDocId(int count) =>
      'activity_milestone_total_$count';

  static String milestoneDeptDocId(String department, int count) =>
      'activity_milestone_${department}_$count';

  static bool _hasUrl(String? value) => (value ?? '').trim().isNotEmpty;

  static bool isFirstPhoto(String? before, String? after) =>
      !_hasUrl(before) && _hasUrl(after);

  static bool isPhotoChange(String? before, String? after) =>
      _hasUrl(after) && (before ?? '').trim() != (after ?? '').trim();

  static String _field(Map<String, dynamic>? data, String key) =>
      (data?[key] ?? '').toString().trim();

  static bool isMeaningfulProfileChange(
    Map<String, dynamic>? before,
    Map<String, dynamic> after,
  ) {
    for (final key in meaningfulFields) {
      if (_field(before, key) != _field(after, key)) return true;
    }
    return false;
  }

  static ({int total, int departmentCount}) statsAfterIncrement({
    required int currentTotal,
    required int currentDepartmentCount,
    required String department,
  }) {
    return (
      total: currentTotal + 1,
      departmentCount:
          department.trim().isEmpty ? 0 : currentDepartmentCount + 1,
    );
  }

  static bool isMilestone(int count, int step) {
    if (count <= 0 || step <= 0) return false;
    return count % step == 0;
  }

  static bool enabledFor(AppSettings settings, FeedActivityType type) {
    if (!settings.feedActivityEnabled) return false;
    switch (type) {
      case FeedActivityType.joined:
        return settings.activityNewMember;
      case FeedActivityType.photo:
        return settings.activityPhoto;
      case FeedActivityType.updated:
        return settings.activityProfileUpdated;
      case FeedActivityType.milestone:
        return settings.activityMilestones;
    }
  }
}
