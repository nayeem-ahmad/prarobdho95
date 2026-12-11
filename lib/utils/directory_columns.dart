import 'package:shared_preferences/shared_preferences.dart';

import '../constants/profile_constants.dart';

class DirectoryColumn {
  const DirectoryColumn({
    required this.id,
    required this.label,
    this.flex = 2,
    this.minWidth = 80,
  });

  final String id;
  final String label;
  final int flex;
  final double minWidth;
}

class DirectoryColumns {
  static const List<DirectoryColumn> all = [
    DirectoryColumn(id: 'id', label: 'ID', flex: 3, minWidth: 128),
    DirectoryColumn(id: 'name', label: 'Name', flex: 4, minWidth: 140),
    DirectoryColumn(id: 'dept', label: 'Dept', flex: 2, minWidth: 56),
    DirectoryColumn(id: 'nickname', label: 'Nickname', flex: 2, minWidth: 90),
    DirectoryColumn(id: 'email', label: 'Email', flex: 4, minWidth: 160),
    DirectoryColumn(id: 'mobile', label: 'Mobile', flex: 3, minWidth: 110),
    DirectoryColumn(
      id: 'currentCountry',
      label: 'Current Country',
      flex: 3,
      minWidth: 120,
    ),
    DirectoryColumn(
      id: 'currentDistrict',
      label: 'Current District',
      flex: 3,
      minWidth: 110,
    ),
    DirectoryColumn(
      id: 'homeDistrict',
      label: 'Home District',
      flex: 3,
      minWidth: 110,
    ),
  ];

  static Set<String> get defaultVisibleIds =>
      all.map((column) => column.id).toSet();

  static Set<String> fromStored(List<String>? ids) {
    if (ids == null || ids.isEmpty) return defaultVisibleIds;
    final known = all.map((column) => column.id).toSet();
    final kept = ids.where(known.contains).toSet();
    if (kept.isEmpty) return defaultVisibleIds;
    return kept;
  }

  static Set<String> toggle(Set<String> visible, String id) {
    if (!all.any((column) => column.id == id)) return Set<String>.from(visible);
    final next = Set<String>.from(visible);
    if (next.contains(id)) {
      if (next.length <= 1) return next;
      next.remove(id);
    } else {
      next.add(id);
    }
    return next;
  }

  static List<DirectoryColumn> visible(Set<String> visibleIds) {
    return all.where((column) => visibleIds.contains(column.id)).toList();
  }

  static String valueFor(String id, Map<String, dynamic> data) {
    final raw = switch (id) {
      'id' => data['studentId'],
      'name' => data['displayName'],
      'dept' => ProfileConstants.departmentFrom(data),
      'nickname' => data['nickName'],
      'email' => data['email'],
      'mobile' => data['phoneNumber'],
      'currentCountry' => data['country'],
      'currentDistrict' => data['currentDistrict'],
      'homeDistrict' => data['homeDistrict'],
      _ => null,
    };
    final text = raw?.toString().trim() ?? '';
    return text.isEmpty ? '-' : text;
  }

  static String callTargetId(String userId, Map<String, dynamic> data) {
    final merged = data['mergedToUid']?.toString().trim() ?? '';
    if (merged.isNotEmpty) return merged;
    return userId;
  }

  static bool isSelf(
    String userId,
    Map<String, dynamic> data,
    String? currentUserId,
  ) {
    if (currentUserId == null || currentUserId.isEmpty) return false;
    if (userId == currentUserId) return true;
    if (callTargetId(userId, data) == currentUserId) return true;
    final uid = data['uid']?.toString().trim() ?? '';
    return uid.isNotEmpty && uid == currentUserId;
  }

  static String? photoUrl(Map<String, dynamic> data) {
    final raw = data['photoUrl']?.toString().trim() ?? '';
    return raw.isEmpty ? null : raw;
  }

  static String displayInitial(Map<String, dynamic> data) {
    final name = data['displayName']?.toString().trim() ?? '';
    if (name.isNotEmpty) return name[0].toUpperCase();
    final studentId = data['studentId']?.toString().trim() ?? '';
    if (studentId.isNotEmpty) return studentId[0].toUpperCase();
    return '?';
  }
}

class DirectoryColumnPrefs {
  static const storageKey = 'directory_visible_columns';

  static Future<Set<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return DirectoryColumns.fromStored(prefs.getStringList(storageKey));
  }

  static Future<void> save(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final ordered = DirectoryColumns.all
        .where((column) => ids.contains(column.id))
        .map((column) => column.id)
        .toList();
    await prefs.setStringList(storageKey, ordered);
  }
}
