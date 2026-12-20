import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';

import '../constants/profile_constants.dart';
import '../models/membership_access.dart';

enum DirectoryExportFormat { csv, excel }

class DirectoryExportFile {
  const DirectoryExportFile({
    required this.filename,
    required this.bytes,
    required this.mimeType,
  });

  final String filename;
  final Uint8List bytes;
  final String mimeType;
}

class DirectoryExport {
  static const List<String> headers = [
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
  ];

  static bool include(Map<String, dynamic> data) {
    if (!MembershipAccess.isVisibleInDirectory(data)) return false;
    final merged = data['mergedToUid']?.toString().trim() ?? '';
    return merged.isEmpty;
  }

  static List<Map<String, dynamic>> select(
    Iterable<Map<String, dynamic>> docs,
  ) {
    final kept = docs.where(include).toList();
    kept.sort((a, b) {
      final idA = a['studentId']?.toString().trim() ?? '';
      final idB = b['studentId']?.toString().trim() ?? '';
      if (idA.isEmpty && idB.isEmpty) {
        return _nameOf(a).toLowerCase().compareTo(_nameOf(b).toLowerCase());
      }
      if (idA.isEmpty) return 1;
      if (idB.isEmpty) return -1;
      final idCmp = idA.toLowerCase().compareTo(idB.toLowerCase());
      if (idCmp != 0) return idCmp;
      return _nameOf(a).toLowerCase().compareTo(_nameOf(b).toLowerCase());
    });
    return kept;
  }

  static List<String> row(Map<String, dynamic> data) {
    return [
      _cell(data['studentId']),
      _cell(data['displayName']),
      _cell(data['nickName']),
      _cell(data['email']),
      _cell(data['phoneNumber']),
      _cell(data['alternatePhone']),
      _cell(ProfileConstants.departmentFrom(data)),
      _cell(ProfileConstants.hallFrom(data)),
      _cell(data['hallRoom']),
      _cell(data['profession']),
      _cell(data['professionalDetails']),
      _cell(data['company']),
      _cell(data['workLocation']),
      _cell(data['linkedIn']),
      _cell(data['bloodGroup']),
      _cell(data['dateOfBirth']),
      ProfileConstants.countryOrDefault(data['country']?.toString()),
      _cell(data['currentDistrict']),
      _cell(data['address']),
      _cell(data['residentialArea']),
      _cell(data['homeDistrict']),
      _cell(data['poloSize']),
      _cell(data['role'], fallback: 'member'),
      ApprovalStatus.fromData(data).value,
    ];
  }

  static String toCsv(List<Map<String, dynamic>> members) {
    final table = <List<String>>[
      headers,
      ...members.map(row),
    ];
    return '\uFEFF${const ListToCsvConverter().convert(table)}';
  }

  static String toExcel(List<Map<String, dynamic>> members) {
    final buffer = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<?mso-application progid="Excel.Sheet"?>')
      ..writeln(
        '<Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet" '
        'xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet">',
      )
      ..writeln(' <Worksheet ss:Name="Directory">')
      ..writeln('  <Table>');
    _writeExcelRow(buffer, headers);
    for (final member in members) {
      _writeExcelRow(buffer, row(member));
    }
    buffer
      ..writeln('  </Table>')
      ..writeln(' </Worksheet>')
      ..writeln('</Workbook>');
    return buffer.toString();
  }

  static String filename(DirectoryExportFormat format, DateTime now) {
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final ext = format == DirectoryExportFormat.csv ? 'csv' : 'xls';
    return 'prarobdho95-directory-$y-$m-$d.$ext';
  }

  static DirectoryExportFile build(
    List<Map<String, dynamic>> members,
    DirectoryExportFormat format, {
    required DateTime now,
  }) {
    final body = format == DirectoryExportFormat.csv
        ? toCsv(members)
        : toExcel(members);
    return DirectoryExportFile(
      filename: filename(format, now),
      bytes: Uint8List.fromList(utf8.encode(body)),
      mimeType: format == DirectoryExportFormat.csv
          ? 'text/csv'
          : 'application/vnd.ms-excel',
    );
  }

  static String _nameOf(Map<String, dynamic> data) =>
      data['displayName']?.toString().trim() ?? '';

  static String _cell(Object? value, {String fallback = ''}) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  static void _writeExcelRow(StringBuffer buffer, List<String> cells) {
    buffer.writeln('   <Row>');
    for (final cell in cells) {
      buffer.writeln(
        '    <Cell><Data ss:Type="String">${_xmlEscape(cell)}</Data></Cell>',
      );
    }
    buffer.writeln('   </Row>');
  }

  static String _xmlEscape(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }
}
