import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/admin_tool.dart';
import 'package:prarobdho95/models/user_role.dart';
import 'package:prarobdho95/utils/app_paths.dart';

void main() {
  test('member has no admin chips', () {
    expect(AdminTool.chipsFor(UserRole.member), isEmpty);
  });

  test('groupAdmin only gets Members', () {
    expect(AdminTool.chipsFor(UserRole.groupAdmin), [AdminTool.members]);
    expect(AdminTool.members.label, 'Members');
  });

  test('admin chips are Members through Settings then Export Directory', () {
    expect(AdminTool.chipsFor(UserRole.admin), [
      AdminTool.members,
      AdminTool.home,
      AdminTool.notices,
      AdminTool.albums,
      AdminTool.notifications,
      AdminTool.settings,
      AdminTool.exportDirectory,
    ]);
    expect(AdminTool.home.label, 'Home');
    expect(AdminTool.notices.label, 'Notices');
    expect(AdminTool.albums.label, 'Albums');
    expect(AdminTool.notifications.label, 'Notifications');
    expect(AdminTool.settings.label, 'Settings');
    expect(AdminTool.exportDirectory.label, 'Export Directory');
  });

  test('superAdmin adds Export Directory, Import CSV, and Clear Data last', () {
    final chips = AdminTool.chipsFor(UserRole.superAdmin);
    expect(chips.length, 9);
    expect(chips.last, AdminTool.clearData);
    expect(chips[chips.length - 2], AdminTool.importCsv);
    expect(chips[chips.length - 3], AdminTool.exportDirectory);
    expect(AdminTool.exportDirectory.label, 'Export Directory');
    expect(AdminTool.importCsv.label, 'Import CSV');
    expect(AdminTool.clearData.label, 'Clear Data');
  });

  test('groupAdmin has no Export Directory', () {
    expect(
      AdminTool.chipsFor(UserRole.groupAdmin),
      isNot(contains(AdminTool.exportDirectory)),
    );
  });

  test('admin tools map to shareable paths', () {
    expect(AppPaths.pathForAdminTool(AdminTool.members), '/admin/members');
    expect(AppPaths.pathForAdminTool(AdminTool.settings), '/admin/settings');
    expect(AppPaths.pathForAdminTool(AdminTool.importCsv), '/admin/import');
  });
}
