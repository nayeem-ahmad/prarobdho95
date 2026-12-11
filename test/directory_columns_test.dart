import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/directory_columns.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('web directory columns are ID, Name, Dept, Nickname, Email, Mobile, Current Country, Current District, Home District', () {
    expect(
      DirectoryColumns.all.map((c) => c.label).toList(),
      [
        'ID',
        'Name',
        'Dept',
        'Nickname',
        'Email',
        'Mobile',
        'Current Country',
        'Current District',
        'Home District',
      ],
    );
  });

  test('cell values come from profile fields, with Dept from department then graduationSubject', () {
    final data = {
      'studentId': '950101',
      'displayName': 'Nayeem Ahmad',
      'department': 'CSE',
      'graduationSubject': 'EEE',
      'nickName': 'Nayeem',
      'email': 'nayeem@example.com',
      'phoneNumber': '+8801711000000',
      'country': 'Canada',
      'currentDistrict': 'Toronto',
      'homeDistrict': 'Dhaka',
    };

    expect(DirectoryColumns.valueFor('id', data), '950101');
    expect(DirectoryColumns.valueFor('name', data), 'Nayeem Ahmad');
    expect(DirectoryColumns.valueFor('dept', data), 'CSE');
    expect(DirectoryColumns.valueFor('nickname', data), 'Nayeem');
    expect(DirectoryColumns.valueFor('email', data), 'nayeem@example.com');
    expect(DirectoryColumns.valueFor('mobile', data), '+8801711000000');
    expect(DirectoryColumns.valueFor('currentCountry', data), 'Canada');
    expect(DirectoryColumns.valueFor('currentDistrict', data), 'Toronto');
    expect(DirectoryColumns.valueFor('homeDistrict', data), 'Dhaka');

    expect(
      DirectoryColumns.valueFor('dept', {'graduationSubject': 'che'}),
      'ChE',
    );
  });

  test('empty cell values display as a dash', () {
    expect(DirectoryColumns.valueFor('name', {}), '-');
    expect(DirectoryColumns.valueFor('dept', {'graduationSubject': 'Economics'}), '-');
    expect(DirectoryColumns.valueFor('currentCountry', {'country': '  '}), '-');
  });

  test('stored column ids restore known columns and fall back to all when empty or unknown', () {
    expect(DirectoryColumns.fromStored(null), DirectoryColumns.defaultVisibleIds);
    expect(DirectoryColumns.fromStored([]), DirectoryColumns.defaultVisibleIds);
    expect(DirectoryColumns.fromStored(['nope']), DirectoryColumns.defaultVisibleIds);
    expect(
      DirectoryColumns.fromStored(['name', 'email', 'nope']),
      {'name', 'email'},
    );
  });

  test('toggling hides and shows a column but keeps at least one visible', () {
    var visible = {'name', 'email'};
    visible = DirectoryColumns.toggle(visible, 'email');
    expect(visible, {'name'});

    visible = DirectoryColumns.toggle(visible, 'name');
    expect(visible, {'name'});

    visible = DirectoryColumns.toggle(visible, 'dept');
    expect(visible, {'name', 'dept'});
  });

  test('column visibility is remembered in local prefs', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await DirectoryColumnPrefs.load(), DirectoryColumns.defaultVisibleIds);

    await DirectoryColumnPrefs.save({'id', 'name', 'dept'});
    expect(await DirectoryColumnPrefs.load(), {'id', 'name', 'dept'});
  });

  test('call target uses mergedToUid when the directory row is a CSV member', () {
    expect(DirectoryColumns.callTargetId('csv_950101', {}), 'csv_950101');
    expect(
      DirectoryColumns.callTargetId('csv_950101', {'mergedToUid': 'auth-uid'}),
      'auth-uid',
    );
    expect(
      DirectoryColumns.callTargetId('csv_950101', {'mergedToUid': '  '}),
      'csv_950101',
    );
  });

  test('directory row is self when doc id, uid, or mergedToUid matches the signed-in user', () {
    expect(DirectoryColumns.isSelf('u1', {}, null), isFalse);
    expect(DirectoryColumns.isSelf('u1', {}, 'u1'), isTrue);
    expect(DirectoryColumns.isSelf('csv_1', {'mergedToUid': 'u1'}, 'u1'), isTrue);
    expect(DirectoryColumns.isSelf('csv_1', {'uid': 'u1'}, 'u1'), isTrue);
    expect(DirectoryColumns.isSelf('u2', {}, 'u1'), isFalse);
  });
}
