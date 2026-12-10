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
