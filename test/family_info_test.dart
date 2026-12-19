import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/family_info.dart';

void main() {
  group('FamilyChild', () {
    test('ageIn is nowYear minus birthYear', () {
      const child = FamilyChild(name: 'Amina', birthYear: 2014);
      expect(child.ageIn(2026), 12);
      expect(const FamilyChild(name: 'Amina').ageIn(2026), isNull);
      expect(const FamilyChild(name: 'Amina', birthYear: 2028).ageIn(2026), 0);
    });

    test('displayLine joins name, gender, and rough age', () {
      expect(
        const FamilyChild(
          name: 'Amina',
          gender: 'daughter',
          birthYear: 2014,
        ).displayLine(nowYear: 2026),
        'Amina · daughter · ~12',
      );
      expect(
        const FamilyChild(name: 'Rahim').displayLine(nowYear: 2026),
        'Rahim',
      );
    });
  });

  group('FamilyInfo', () {
    test('missing map is empty with both flags off', () {
      final info = FamilyInfo.fromMap('u1', null);
      expect(info.uid, 'u1');
      expect(info.spouseName, '');
      expect(info.children, isEmpty);
      expect(info.visibleToSelf, isFalse);
      expect(info.visibleToFriends, isFalse);
      expect(info.isEmpty, isTrue);
    });

    test('fromMap reads children maps and flags', () {
      final info = FamilyInfo.fromMap('u2', {
        'spouseName': 'Nadia',
        'children': [
          {'name': 'Amina', 'gender': 'daughter', 'birthYear': 2014},
          {'name': 'Rahim', 'gender': 'son'},
        ],
        'visibleToSelf': true,
        'visibleToFriends': true,
      });
      expect(info.spouseName, 'Nadia');
      expect(info.children, hasLength(2));
      expect(info.children[0].name, 'Amina');
      expect(info.children[0].gender, 'daughter');
      expect(info.children[0].birthYear, 2014);
      expect(info.children[1].name, 'Rahim');
      expect(info.children[1].gender, 'son');
      expect(info.children[1].birthYear, isNull);
      expect(info.visibleToSelf, isTrue);
      expect(info.visibleToFriends, isTrue);
      expect(info.isEmpty, isFalse);
    });

    test('fromMap falls back to childrenNames strings', () {
      final info = FamilyInfo.fromMap('u2', {
        'spouseName': 'Nadia',
        'childrenNames': ['Amina', 'Rahim'],
      });
      expect(info.children.map((c) => c.name), ['Amina', 'Rahim']);
      expect(info.children.every((c) => c.gender.isEmpty), isTrue);
      expect(info.children.every((c) => c.birthYear == null), isTrue);
    });

    test('toMap writes sanitized children and not childrenNames', () {
      final info = FamilyInfo(
        uid: 'u3',
        spouseName: '  Nadia  ',
        children: const [
          FamilyChild(name: ' Amina ', gender: 'daughter', birthYear: 2014),
          FamilyChild(name: ''),
          FamilyChild(name: 'Rahim', gender: 'other', birthYear: 1979),
        ],
        visibleToSelf: true,
      );
      final map = info.toMap();
      expect(map['spouseName'], 'Nadia');
      expect(map.containsKey('childrenNames'), isFalse);
      expect(map['children'], [
        {'name': 'Amina', 'gender': 'daughter', 'birthYear': 2014},
        {'name': 'Rahim', 'gender': ''},
      ]);
      expect(map['visibleToSelf'], isTrue);
      expect(map['visibleToFriends'], isFalse);
    });

    test('sanitizeChildren drops blanks and caps at 12', () {
      final names = List<String>.generate(15, (i) => 'Child $i');
      names.addAll(['', '  ']);
      final sanitized = FamilyInfo.sanitizeChildren(names);
      expect(sanitized, hasLength(12));
      expect(sanitized.first, 'Child 0');
      expect(sanitized.last, 'Child 11');
    });

    test('shouldPersist is false for a blank new record', () {
      expect(const FamilyInfo(uid: 'u1').shouldPersist, isFalse);
      expect(
        const FamilyInfo(uid: 'u1', visibleToSelf: true).shouldPersist,
        isTrue,
      );
      expect(
        const FamilyInfo(uid: 'u1', spouseName: 'Nadia').shouldPersist,
        isTrue,
      );
    });

    test('copyWith replaces listed fields', () {
      const info = FamilyInfo(uid: 'u4', spouseName: 'A');
      final next = info.copyWith(
        spouseName: 'B',
        children: const [FamilyChild(name: 'C')],
        visibleToFriends: true,
      );
      expect(next.uid, 'u4');
      expect(next.spouseName, 'B');
      expect(next.children.single.name, 'C');
      expect(next.visibleToSelf, isFalse);
      expect(next.visibleToFriends, isTrue);
    });
  });

  group('FamilyAccess', () {
    test('admin can read even when the record is missing', () {
      expect(
        FamilyAccess.canRead(
          isAdmin: true,
          isOwner: false,
          exists: false,
          visibleToSelf: false,
          visibleToFriends: false,
        ),
        isTrue,
      );
    });

    test('classmate cannot read a missing or private record', () {
      expect(
        FamilyAccess.canRead(
          isAdmin: false,
          isOwner: false,
          exists: false,
          visibleToSelf: true,
          visibleToFriends: true,
        ),
        isFalse,
      );
      expect(
        FamilyAccess.canRead(
          isAdmin: false,
          isOwner: false,
          exists: true,
          visibleToSelf: true,
          visibleToFriends: false,
        ),
        isFalse,
      );
    });

    test('owner reads only when visibleToSelf and the record exists', () {
      expect(
        FamilyAccess.canRead(
          isAdmin: false,
          isOwner: true,
          exists: true,
          visibleToSelf: false,
          visibleToFriends: true,
        ),
        isFalse,
      );
      expect(
        FamilyAccess.canRead(
          isAdmin: false,
          isOwner: true,
          exists: true,
          visibleToSelf: true,
          visibleToFriends: false,
        ),
        isTrue,
      );
    });

    test('classmate reads when visibleToFriends', () {
      expect(
        FamilyAccess.canRead(
          isAdmin: false,
          isOwner: false,
          exists: true,
          visibleToSelf: false,
          visibleToFriends: true,
        ),
        isTrue,
      );
    });

    test('owner edits details only when visibleToSelf', () {
      expect(
        FamilyAccess.canEditDetails(
          isAdmin: false,
          isOwner: true,
          exists: true,
          visibleToSelf: false,
        ),
        isFalse,
      );
      expect(
        FamilyAccess.canEditDetails(
          isAdmin: false,
          isOwner: true,
          exists: true,
          visibleToSelf: true,
        ),
        isTrue,
      );
      expect(
        FamilyAccess.canEditDetails(
          isAdmin: true,
          isOwner: false,
          exists: false,
          visibleToSelf: false,
        ),
        isTrue,
      );
    });

    test('only admin edits visibility', () {
      expect(FamilyAccess.canEditVisibility(isAdmin: true), isTrue);
      expect(FamilyAccess.canEditVisibility(isAdmin: false), isFalse);
    });
  });
}
