import 'dart:math' as math;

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

  static int compareRows(
    Map<String, dynamic> a,
    Map<String, dynamic> b,
    String columnId,
    bool ascending,
  ) {
    final valueA = valueFor(columnId, a);
    final valueB = valueFor(columnId, b);
    final aEmpty = valueA == '-';
    final bEmpty = valueB == '-';
    if (aEmpty && bEmpty) return 0;
    if (aEmpty) return 1;
    if (bEmpty) return -1;
    final cmp = valueA.toLowerCase().compareTo(valueB.toLowerCase());
    return ascending ? cmp : -cmp;
  }

  static ({String columnId, bool ascending}) nextSort(
    String currentColumnId,
    bool currentAscending,
    String tappedColumnId,
  ) {
    if (currentColumnId == tappedColumnId) {
      return (columnId: tappedColumnId, ascending: !currentAscending);
    }
    return (columnId: tappedColumnId, ascending: true);
  }

  static Map<String, double> widthsFromStored(List<String>? entries) {
    if (entries == null || entries.isEmpty) return {};
    final known = all.map((column) => column.id).toSet();
    final widths = <String, double>{};
    for (final entry in entries) {
      final sep = entry.lastIndexOf(':');
      if (sep <= 0 || sep == entry.length - 1) continue;
      final id = entry.substring(0, sep);
      if (!known.contains(id)) continue;
      final parsed = double.tryParse(entry.substring(sep + 1));
      if (parsed == null) continue;
      widths[id] = parsed;
    }
    return widths;
  }

  static List<String> widthsToStored(Map<String, double> widths) {
    final known = all.map((column) => column.id).toSet();
    return widths.entries
        .where((entry) => known.contains(entry.key))
        .map((entry) => '${entry.key}:${entry.value}')
        .toList();
  }

  static Map<String, double> layoutWidths({
    required List<DirectoryColumn> columns,
    required Map<String, double> stored,
    required double viewportWidth,
    double actionWidth = 176,
    double horizontalPadding = 32,
  }) {
    final custom = <String, double>{};
    for (final column in columns) {
      final storedWidth = stored[column.id];
      if (storedWidth == null) continue;
      custom[column.id] = math.max(column.minWidth, storedWidth);
    }

    final flexColumns =
        columns.where((column) => !custom.containsKey(column.id)).toList();
    final fixedTotal = custom.values.fold<double>(0, (sum, width) => sum + width);
    final flexMin =
        flexColumns.fold<double>(0, (sum, column) => sum + column.minWidth);
    final flexWeight =
        flexColumns.fold<int>(0, (sum, column) => sum + column.flex);
    final tableMin = fixedTotal + flexMin + actionWidth + horizontalPadding;
    final extra = math.max(0.0, math.max(viewportWidth, tableMin) - tableMin);

    final result = Map<String, double>.from(custom);
    if (flexColumns.isEmpty) return result;

    var allocated = 0.0;
    for (var i = 0; i < flexColumns.length; i++) {
      final column = flexColumns[i];
      final share = i == flexColumns.length - 1
          ? extra - allocated
          : extra * (column.flex / flexWeight);
      if (i < flexColumns.length - 1) allocated += share;
      result[column.id] = column.minWidth + share;
    }
    return result;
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

  /// Members may edit their own auth-uid row. Admins (`canEditOthers`) may
  /// edit any row. Merged CSV duplicates are not treated as self here.
  static bool canEditRow({
    required String userId,
    String? currentUserId,
    bool canEditOthers = false,
  }) {
    if (canEditOthers) return true;
    return currentUserId != null &&
        currentUserId.isNotEmpty &&
        currentUserId == userId;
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
  static const widthsKey = 'directory_column_widths';
  static const sortColumnKey = 'directory_sort_column';
  static const sortAscendingKey = 'directory_sort_ascending';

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

  static Future<Map<String, double>> loadWidths() async {
    final prefs = await SharedPreferences.getInstance();
    return DirectoryColumns.widthsFromStored(prefs.getStringList(widthsKey));
  }

  static Future<void> saveWidths(Map<String, double> widths) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      widthsKey,
      DirectoryColumns.widthsToStored(widths),
    );
  }

  static Future<({String columnId, bool ascending})> loadSort() async {
    final prefs = await SharedPreferences.getInstance();
    final columnId = prefs.getString(sortColumnKey);
    final known = DirectoryColumns.all.map((column) => column.id).toSet();
    if (columnId == null || !known.contains(columnId)) {
      return (columnId: 'id', ascending: true);
    }
    return (
      columnId: columnId,
      ascending: prefs.getBool(sortAscendingKey) ?? true,
    );
  }

  static Future<void> saveSort(String columnId, bool ascending) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(sortColumnKey, columnId);
    await prefs.setBool(sortAscendingKey, ascending);
  }
}
