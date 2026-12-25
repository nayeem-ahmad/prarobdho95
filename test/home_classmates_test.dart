import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/home_classmates.dart';

MapEntry<String, Map<String, dynamic>> _member(
  String id, {
  String? name,
  String? studentId,
  String? department,
  String? currentDistrict,
  String? homeDistrict,
  String approval = 'approved',
}) {
  return MapEntry(id, {
    'displayName': name,
    'studentId': studentId,
    'department': department,
    'currentDistrict': currentDistrict,
    'homeDistrict': homeDistrict,
    'approvalStatus': approval,
  });
}

void main() {
  test('subtitle joins department and current district', () {
    expect(
      classmateSubtitle({
        'department': 'CE',
        'currentDistrict': 'Dhaka',
      }),
      'CE · Dhaka',
    );
  });

  test('subtitle falls back to home district then department', () {
    expect(
      classmateSubtitle({
        'department': 'CSE',
        'homeDistrict': 'Chattogram',
      }),
      'CSE · Chattogram',
    );
    expect(classmateSubtitle({'department': 'EEE'}), 'EEE');
    expect(classmateSubtitle({'currentDistrict': 'Khulna'}), 'Khulna');
    expect(classmateSubtitle({}), '');
  });

  test('pickClassmates drops pending members and keeps eight by student id', () {
    final users = [
      _member('p', name: 'Pending', studentId: '95000001', approval: 'pending'),
      _member('r', name: 'Rejected', studentId: '95000002', approval: 'rejected'),
      for (var i = 1; i <= 10; i++)
        _member(
          'u$i',
          name: 'Member ${10 - i}',
          studentId: '951000${i.toString().padLeft(2, '0')}',
          department: 'CE',
        ),
    ];

    final picked = pickClassmates(users);

    expect(picked, hasLength(8));
    expect(picked.map((c) => c.id), [
      'u1',
      'u2',
      'u3',
      'u4',
      'u5',
      'u6',
      'u7',
      'u8',
    ]);
    expect(picked.any((c) => c.id == 'p' || c.id == 'r'), isFalse);
  });

  test('pickClassmates sorts empty student ids last then by name', () {
    final picked = pickClassmates([
      _member('b', name: 'Zara', studentId: ''),
      _member('c', name: 'Adam', studentId: ''),
      _member('a', name: 'Nayeem', studentId: '95301023'),
    ]);

    expect(picked.map((c) => c.id), ['a', 'c', 'b']);
    expect(picked.first.displayName, 'Nayeem');
  });

  test('pickClassmates keeps the viewer department unless allDepartments', () {
    final users = [
      _member('ce1', name: 'Ada', studentId: '95100001', department: 'CE'),
      _member('cse1', name: 'Nayeem', studentId: '95100002', department: 'CSE'),
      _member('ce2', name: 'Zara', studentId: '95100003', department: 'CE'),
      _member('eee1', name: 'Omar', studentId: '95100004', department: 'EEE'),
    ];

    final mine = pickClassmates(users, viewerDepartment: 'CSE');
    expect(mine.map((c) => c.id), ['cse1']);

    final all = pickClassmates(
      users,
      viewerDepartment: 'CSE',
      allDepartments: true,
    );
    expect(all.map((c) => c.id), ['ce1', 'cse1', 'ce2', 'eee1']);
  });

  test('pickClassmates shows every department when the viewer has none', () {
    final users = [
      _member('ce1', name: 'Ada', studentId: '95100001', department: 'CE'),
      _member('cse1', name: 'Nayeem', studentId: '95100002', department: 'CSE'),
    ];

    expect(
      pickClassmates(users, viewerDepartment: '').map((c) => c.id),
      ['ce1', 'cse1'],
    );
    expect(
      pickClassmates(users).map((c) => c.id),
      ['ce1', 'cse1'],
    );
  });
}
