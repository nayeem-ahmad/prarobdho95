import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/constants/profile_constants.dart';

void main() {
  test('departments are the BUET codes in the requested order', () {
    expect(ProfileConstants.departments, [
      'CE',
      'CSE',
      'EEE',
      'ME',
      'ChE',
      'URP',
      'WRE',
      'Arch',
      'IPE',
      'NAME',
      'MME',
    ]);
  });

  test('country defaults to Bangladesh', () {
    expect(ProfileConstants.countryOrDefault(null), 'Bangladesh');
    expect(ProfileConstants.countryOrDefault(''), 'Bangladesh');
    expect(ProfileConstants.countryOrDefault('  '), 'Bangladesh');
    expect(ProfileConstants.countryOrDefault('Canada'), 'Canada');
    expect(ProfileConstants.isBangladesh(null), isTrue);
    expect(ProfileConstants.isBangladesh('bangladesh'), isTrue);
    expect(ProfileConstants.isBangladesh('Canada'), isFalse);
    expect(ProfileConstants.countries.first, 'Bangladesh');
    expect(ProfileConstants.countries.contains('United States'), isTrue);
  });

  test('departmentFrom prefers department over graduationSubject', () {
    expect(
      ProfileConstants.departmentFrom({
        'department': 'CSE',
        'graduationSubject': 'EEE',
      }),
      'CSE',
    );
  });

  test('departmentFrom maps a matching graduationSubject', () {
    expect(
      ProfileConstants.departmentFrom({'graduationSubject': 'cse'}),
      'CSE',
    );
  });

  test('departmentFrom ignores non-department graduation subjects', () {
    expect(
      ProfileConstants.departmentFrom({'graduationSubject': 'Economics'}),
      isNull,
    );
  });

  test('halls are the BUET halls in the requested order', () {
    expect(ProfileConstants.halls, [
      'Nazrul Islam Hall',
      'Shahid Smrity Hall',
      'Ahsanullah Hall',
      'Chhatri Hall',
      'Titumir Hall',
      'Sher-e-Bangla Hall',
      'Abdur Rashid Hall',
      'Suhrawardy Hall',
    ]);
  });

  test('hallFrom maps a matching hall name', () {
    expect(
      ProfileConstants.hallFrom({'hallName': 'titumir hall'}),
      'Titumir Hall',
    );
    expect(
      ProfileConstants.hallFrom({'hallName': 'Chhatri Hall'}),
      'Chhatri Hall',
    );
  });

  test('hallFrom ignores unknown halls', () {
    expect(ProfileConstants.hallFrom({'hallName': 'Unknown Hall'}), isNull);
    expect(ProfileConstants.hallFrom({'hallName': ''}), isNull);
    expect(ProfileConstants.hallFrom({}), isNull);
  });

  test('hallRoomError allows empty or 3-4 digits', () {
    expect(ProfileConstants.hallRoomError(null), isNull);
    expect(ProfileConstants.hallRoomError(''), isNull);
    expect(ProfileConstants.hallRoomError('  '), isNull);
    expect(ProfileConstants.hallRoomError('201'), isNull);
    expect(ProfileConstants.hallRoomError('1012'), isNull);
    expect(ProfileConstants.hallRoomError('012'), isNull);
  });

  test('hallRoomError rejects rooms that are not 3 or 4 digits', () {
    expect(ProfileConstants.hallRoomError('12'), isNotNull);
    expect(ProfileConstants.hallRoomError('12345'), isNotNull);
    expect(ProfileConstants.hallRoomError('12a'), isNotNull);
    expect(ProfileConstants.hallRoomError('20 1'), isNotNull);
  });

  test('districts include all 64 Bangladesh districts', () {
    expect(ProfileConstants.districts, hasLength(64));
    expect(ProfileConstants.districts, contains('Chapai Nawabganj'));
    expect(
      ProfileConstants.districts,
      List<String>.from(ProfileConstants.districts)..sort(),
    );
  });

  test('currentDistrictForSave uses BD districts or free text', () {
    expect(
      ProfileConstants.currentDistrictForSave(
        country: 'Bangladesh',
        selectedDistrict: 'Dhaka',
        freeTextDistrict: 'Toronto',
      ),
      'Dhaka',
    );
    expect(
      ProfileConstants.currentDistrictForSave(
        country: 'Canada',
        selectedDistrict: 'Dhaka',
        freeTextDistrict: 'Toronto',
      ),
      'Toronto',
    );
    expect(
      ProfileConstants.currentDistrictForSave(
        country: 'Bangladesh',
        selectedDistrict: null,
        freeTextDistrict: 'Dhaka',
      ),
      isNull,
    );
  });
}
