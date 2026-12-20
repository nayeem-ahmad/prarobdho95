import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/directory_export.dart';

void main() {
  test('headers are the roster columns in spec order', () {
    expect(DirectoryExport.headers.first, 'Student ID');
    expect(DirectoryExport.headers.last, 'Approval Status');
    expect(DirectoryExport.headers, [
      'Student ID',
      'Name',
      'Nickname',
      'Email',
      'Mobile',
      'Alternate Phone',
      'Department',
      'Hall',
      'Hall Room',
      'Profession',
      'Professional Details',
      'Company',
      'Work Location',
      'LinkedIn',
      'Blood Group',
      'Date of Birth',
      'Current Country',
      'Current District',
      'Current Address',
      'Residential Area',
      'Home District',
      'Polo Size',
      'Role',
      'Approval Status',
    ]);
  });

  test('include keeps approved members and missing approvalStatus', () {
    expect(DirectoryExport.include({'approvalStatus': 'approved'}), isTrue);
    expect(DirectoryExport.include({}), isTrue);
  });

  test('include drops pending, rejected, and merged CSV rows', () {
    expect(DirectoryExport.include({'approvalStatus': 'pending'}), isFalse);
    expect(DirectoryExport.include({'approvalStatus': 'rejected'}), isFalse);
    expect(
      DirectoryExport.include({
        'approvalStatus': 'approved',
        'mergedToUid': 'auth-uid',
      }),
      isFalse,
    );
    expect(
      DirectoryExport.include({
        'approvalStatus': 'approved',
        'mergedToUid': '  ',
      }),
      isTrue,
    );
  });

  test('select sorts by student ID then name, blank ID last', () {
    final selected = DirectoryExport.select([
      {'studentId': '9502001', 'displayName': 'Zara', 'approvalStatus': 'approved'},
      {'studentId': '', 'displayName': 'No Id', 'approvalStatus': 'approved'},
      {'studentId': '9501002', 'displayName': 'Bea', 'approvalStatus': 'approved'},
      {'studentId': '9501001', 'displayName': 'Ada', 'approvalStatus': 'approved'},
      {'studentId': '9501001', 'displayName': 'Cal', 'approvalStatus': 'approved'},
      {'studentId': '9509999', 'displayName': 'Skip', 'approvalStatus': 'pending'},
    ]);
    expect(
      selected.map((row) => '${row['studentId']}|${row['displayName']}').toList(),
      [
        '9501001|Ada',
        '9501001|Cal',
        '9501002|Bea',
        '9502001|Zara',
        '|No Id',
      ],
    );
  });

  test('row uses Directory helpers and empty cells stay empty', () {
    final row = DirectoryExport.row({
      'studentId': '9530101',
      'displayName': 'Ada Lovelace',
      'nickName': 'Ada',
      'email': 'ada@example.com',
      'phoneNumber': '01711',
      'alternatePhone': '01811',
      'department': 'cse',
      'hallName': 'nazrul islam hall',
      'hallRoom': '312',
      'profession': 'Engineer',
      'professionalDetails': 'Software',
      'company': 'Acme',
      'workLocation': 'Dhaka',
      'linkedIn': 'https://linkedin.com/in/ada',
      'bloodGroup': 'A+',
      'dateOfBirth': '1-Jun-76',
      'country': '',
      'currentDistrict': 'Dhaka',
      'address': 'Gulshan',
      'residentialArea': 'Gulshan 2',
      'homeDistrict': 'Chattogram',
      'poloSize': 'L',
      'role': 'admin',
      'approvalStatus': 'approved',
    });
    expect(row[0], '9530101');
    expect(row[1], 'Ada Lovelace');
    expect(row[6], 'CSE');
    expect(row[7], 'Nazrul Islam Hall');
    expect(row[16], 'Bangladesh');
    expect(row[22], 'admin');
    expect(row[23], 'approved');
    expect(DirectoryExport.row({})[1], '');
    expect(DirectoryExport.row({})[22], 'member');
    expect(DirectoryExport.row({})[23], 'approved');
  });

  test('CSV starts with BOM, quotes commas, and uses the dated filename', () {
    final csv = DirectoryExport.toCsv([
      {
        'studentId': '9530101',
        'displayName': 'Ahmad, Nayeem',
        'approvalStatus': 'approved',
      },
    ]);
    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(csv, contains('"Ahmad, Nayeem"'));
    expect(csv, contains('Student ID'));
    expect(
      DirectoryExport.filename(
        DirectoryExportFormat.csv,
        DateTime(2026, 12, 20),
      ),
      'prarobdho95-directory-2026-12-20.csv',
    );
  });

  test('Excel escapes XML and uses an .xls filename', () {
    final xml = DirectoryExport.toExcel([
      {
        'studentId': '9530101',
        'displayName': 'A & B <C>',
        'approvalStatus': 'approved',
      },
    ]);
    expect(xml, contains('A &amp; B &lt;C&gt;'));
    expect(xml, contains('ss:Name="Directory"'));
    expect(xml, isNot(contains('A & B <C>')));
    expect(
      DirectoryExport.filename(
        DirectoryExportFormat.excel,
        DateTime(2026, 12, 20),
      ),
      'prarobdho95-directory-2026-12-20.xls',
    );

    final file = DirectoryExport.build(
      [
        {'displayName': 'Ada', 'approvalStatus': 'approved'},
      ],
      DirectoryExportFormat.excel,
      now: DateTime(2026, 12, 20),
    );
    expect(file.filename, 'prarobdho95-directory-2026-12-20.xls');
    expect(file.mimeType, 'application/vnd.ms-excel');
    expect(utf8.decode(file.bytes), contains('Ada'));
    expect(file.bytes, isA<Uint8List>());
  });
}
