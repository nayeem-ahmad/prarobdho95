class FamilyInfo {
  const FamilyInfo({
    this.uid = '',
    this.spouseName = '',
    this.childrenNames = const [],
    this.visibleToSelf = false,
    this.visibleToFriends = false,
    this.exists = false,
  });

  static const collection = 'family';
  static const spouseMaxLength = 80;
  static const childNameMaxLength = 80;
  static const maxChildren = 12;

  final String uid;
  final String spouseName;
  final List<String> childrenNames;
  final bool visibleToSelf;
  final bool visibleToFriends;
  final bool exists;

  bool get isEmpty =>
      spouseName.trim().isEmpty &&
      childrenNames.every((name) => name.trim().isEmpty);

  bool get shouldPersist =>
      exists || !isEmpty || visibleToSelf || visibleToFriends;

  static String _clip(String value, int max) {
    final trimmed = value.trim();
    if (trimmed.length <= max) return trimmed;
    return trimmed.substring(0, max);
  }

  static List<String> sanitizeChildren(Iterable<dynamic> names) {
    final cleaned = <String>[];
    for (final name in names) {
      if (name == null) continue;
      final clipped = _clip(name.toString(), childNameMaxLength);
      if (clipped.isEmpty) continue;
      cleaned.add(clipped);
      if (cleaned.length >= maxChildren) break;
    }
    return cleaned;
  }

  factory FamilyInfo.fromMap(
    String uid,
    Map<String, dynamic>? data, {
    bool? exists,
  }) {
    if (data == null) {
      return FamilyInfo(uid: uid, exists: exists ?? false);
    }
    final rawChildren = data['childrenNames'];
    return FamilyInfo(
      uid: uid,
      spouseName: _clip(data['spouseName']?.toString() ?? '', spouseMaxLength),
      childrenNames: rawChildren is Iterable
          ? sanitizeChildren(rawChildren)
          : const [],
      visibleToSelf: data['visibleToSelf'] == true,
      visibleToFriends: data['visibleToFriends'] == true,
      exists: exists ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'spouseName': _clip(spouseName, spouseMaxLength),
      'childrenNames': sanitizeChildren(childrenNames),
      'visibleToSelf': visibleToSelf,
      'visibleToFriends': visibleToFriends,
    };
  }

  FamilyInfo copyWith({
    String? uid,
    String? spouseName,
    List<String>? childrenNames,
    bool? visibleToSelf,
    bool? visibleToFriends,
    bool? exists,
  }) {
    return FamilyInfo(
      uid: uid ?? this.uid,
      spouseName: spouseName ?? this.spouseName,
      childrenNames: childrenNames ?? this.childrenNames,
      visibleToSelf: visibleToSelf ?? this.visibleToSelf,
      visibleToFriends: visibleToFriends ?? this.visibleToFriends,
      exists: exists ?? this.exists,
    );
  }
}

class FamilyAccess {
  static bool canRead({
    required bool isAdmin,
    required bool isOwner,
    required bool exists,
    required bool visibleToSelf,
    required bool visibleToFriends,
  }) {
    if (isAdmin) return true;
    if (!exists) return false;
    if (isOwner) return visibleToSelf;
    return visibleToFriends;
  }

  static bool canEditDetails({
    required bool isAdmin,
    required bool isOwner,
    required bool exists,
    required bool visibleToSelf,
  }) {
    if (isAdmin) return true;
    return isOwner && exists && visibleToSelf;
  }

  static bool canEditVisibility({required bool isAdmin}) => isAdmin;
}
