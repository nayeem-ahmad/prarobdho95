import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/family_info.dart';

void main() {
  group('FamilyInfo', () {
    test('missing map is empty with both flags off', () {
      final info = FamilyInfo.fromMap('u1', null);
      expect(info.uid, 'u1');
      expect(info.spouseName, '');
      expect(info.childrenNames, isEmpty);
      expect(info.visibleToSelf, isFalse);
      expect(info.visibleToFriends, isFalse);
      expect(info.isEmpty, isTrue);
    });

    test('fromMap reads names and flags', () {
      final info = FamilyInfo.fromMap('u2', {
        'spouseName': 'Nadia',
        'childrenNames': ['Amina', 'Rahim'],
        'visibleToSelf': true,
        'visibleToFriends': true,
      });
      expect(info.spouseName, 'Nadia');
      expect(info.childrenNames, ['Amina', 'Rahim']);
      expect(info.visibleToSelf, isTrue);
      expect(info.visibleToFriends, isTrue);
      expect(info.isEmpty, isFalse);
    });

    test('toMap writes sanitized children and caps', () {
      final info = FamilyInfo(
        uid: 'u3',
        spouseName: '  Nadia  ',
        childrenNames: [' Amina ', '', 'Rahim', '   '],
        visibleToSelf: true,
      );
      final map = info.toMap();
      expect(map['spouseName'], 'Nadia');
      expect(map['childrenNames'], ['Amina', 'Rahim']);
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
        childrenNames: const ['C'],
        visibleToFriends: true,
      );
      expect(next.uid, 'u4');
      expect(next.spouseName, 'B');
      expect(next.childrenNames, ['C']);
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
