import '../constants/profile_constants.dart';
import '../models/membership_access.dart';

class Classmate {
  final String id;
  final Map<String, dynamic> data;

  const Classmate({required this.id, required this.data});

  String get displayName {
    final name = (data['displayName'] as String?)?.trim() ?? '';
    return name.isEmpty ? 'Member' : name;
  }

  String get photoUrl => (data['photoUrl'] as String?)?.trim() ?? '';

  String get studentId => (data['studentId'] as String?)?.trim() ?? '';

  String get subtitle => classmateSubtitle(data);
}

String classmateSubtitle(Map<String, dynamic> data) {
  final dept = ProfileConstants.departmentFrom(data)?.trim() ?? '';
  final current = (data['currentDistrict'] as String?)?.trim() ?? '';
  final home = (data['homeDistrict'] as String?)?.trim() ?? '';
  final place = current.isNotEmpty ? current : home;
  if (dept.isNotEmpty && place.isNotEmpty) {
    return '$dept · $place';
  }
  if (dept.isNotEmpty) return dept;
  return place;
}

List<Classmate> pickClassmates(
  Iterable<MapEntry<String, Map<String, dynamic>>> users, {
  int limit = 8,
  String? viewerDepartment,
  bool allDepartments = false,
}) {
  final dept = (viewerDepartment ?? '').trim();
  final visible = users
      .where((entry) => MembershipAccess.isVisibleInDirectory(entry.value))
      .where((entry) {
        if (allDepartments || dept.isEmpty) return true;
        return (ProfileConstants.departmentFrom(entry.value) ?? '') == dept;
      })
      .map((entry) => Classmate(id: entry.key, data: entry.value))
      .toList();
  visible.sort((a, b) {
    final aId = a.studentId;
    final bId = b.studentId;
    if (aId.isEmpty != bId.isEmpty) {
      return aId.isEmpty ? 1 : -1;
    }
    final idCmp = aId.compareTo(bId);
    if (idCmp != 0) return idCmp;
    return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
  });
  if (visible.length <= limit) return visible;
  return visible.sublist(0, limit);
}
