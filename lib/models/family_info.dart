class FamilyChild {
  const FamilyChild({
    this.name = '',
    this.gender = '',
    this.birthYear,
  });

  static const nameMaxLength = 80;
  static const minBirthYear = 1980;
  static const maxBirthYear = 2100;
  static const genders = ['son', 'daughter'];

  final String name;
  final String gender;
  final int? birthYear;

  int? ageIn(int nowYear) {
    final year = birthYear;
    if (year == null) return null;
    final age = nowYear - year;
    return age < 0 ? 0 : age;
  }

  String displayLine({required int nowYear}) {
    final parts = <String>[];
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) parts.add(trimmed);
    if (genders.contains(gender)) parts.add(gender);
    final age = ageIn(nowYear);
    if (age != null) parts.add('~$age');
    return parts.join(' · ');
  }

  static String _clip(String value, int max) {
    final trimmed = value.trim();
    if (trimmed.length <= max) return trimmed;
    return trimmed.substring(0, max);
  }

  static String sanitizeGender(Object? value) {
    final gender = (value?.toString() ?? '').trim().toLowerCase();
    return genders.contains(gender) ? gender : '';
  }

  static int? sanitizeBirthYear(Object? value) {
    int? year;
    if (value is int) {
      year = value;
    } else if (value is num) {
      year = value.toInt();
    } else if (value != null) {
      year = int.tryParse(value.toString().trim());
    }
    if (year == null) return null;
    if (year < minBirthYear || year > maxBirthYear) return null;
    return year;
  }

  factory FamilyChild.fromMap(Map<String, dynamic>? data) {
    if (data == null) return const FamilyChild();
    return FamilyChild(
      name: _clip(data['name']?.toString() ?? '', nameMaxLength),
      gender: sanitizeGender(data['gender']),
      birthYear: sanitizeBirthYear(data['birthYear']),
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'name': _clip(name, nameMaxLength),
      'gender': sanitizeGender(gender),
    };
    final year = sanitizeBirthYear(birthYear);
    if (year != null) map['birthYear'] = year;
    return map;
  }

  FamilyChild copyWith({
    String? name,
    String? gender,
    int? birthYear,
    bool clearBirthYear = false,
  }) {
    return FamilyChild(
      name: name ?? this.name,
      gender: gender ?? this.gender,
      birthYear: clearBirthYear ? null : (birthYear ?? this.birthYear),
    );
  }
}

class FamilyInfo {
  const FamilyInfo({
    this.uid = '',
    this.spouseName = '',
    this.children = const [],
    this.visibleToSelf = false,
    this.visibleToFriends = false,
    this.exists = false,
  });

  static const collection = 'family';
  static const spouseMaxLength = 80;
  static const childNameMaxLength = FamilyChild.nameMaxLength;
  static const maxChildren = 12;

  final String uid;
  final String spouseName;
  final List<FamilyChild> children;
  final bool visibleToSelf;
  final bool visibleToFriends;
  final bool exists;

  bool get isEmpty =>
      spouseName.trim().isEmpty &&
      children.every((child) => child.name.trim().isEmpty);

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

  static List<FamilyChild> sanitizeChildList(Iterable<dynamic> raw) {
    final cleaned = <FamilyChild>[];
    for (final item in raw) {
      FamilyChild child;
      if (item is FamilyChild) {
        child = FamilyChild(
          name: FamilyChild._clip(item.name, childNameMaxLength),
          gender: FamilyChild.sanitizeGender(item.gender),
          birthYear: FamilyChild.sanitizeBirthYear(item.birthYear),
        );
      } else if (item is Map) {
        child = FamilyChild.fromMap(Map<String, dynamic>.from(item));
      } else if (item != null) {
        child = FamilyChild(
          name: _clip(item.toString(), childNameMaxLength),
        );
      } else {
        continue;
      }
      if (child.name.isEmpty) continue;
      cleaned.add(child);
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
    final rawChildren = data['children'];
    final List<FamilyChild> children;
    if (rawChildren is Iterable) {
      children = sanitizeChildList(rawChildren);
    } else {
      final rawNames = data['childrenNames'];
      children = rawNames is Iterable
          ? sanitizeChildList(rawNames)
          : const [];
    }
    return FamilyInfo(
      uid: uid,
      spouseName: _clip(data['spouseName']?.toString() ?? '', spouseMaxLength),
      children: children,
      visibleToSelf: data['visibleToSelf'] == true,
      visibleToFriends: data['visibleToFriends'] == true,
      exists: exists ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'spouseName': _clip(spouseName, spouseMaxLength),
      'children': sanitizeChildList(children).map((c) => c.toMap()).toList(),
      'visibleToSelf': visibleToSelf,
      'visibleToFriends': visibleToFriends,
    };
  }

  FamilyInfo copyWith({
    String? uid,
    String? spouseName,
    List<FamilyChild>? children,
    bool? visibleToSelf,
    bool? visibleToFriends,
    bool? exists,
  }) {
    return FamilyInfo(
      uid: uid ?? this.uid,
      spouseName: spouseName ?? this.spouseName,
      children: children ?? this.children,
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
