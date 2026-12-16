import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/admin_tool.dart';
import 'package:prarobdho95/models/user_role.dart';

void main() {
  test('member has no admin chips', () {
    expect(AdminTool.chipsFor(UserRole.member), isEmpty);
  });

  test('groupAdmin only gets Members', () {
    expect(AdminTool.chipsFor(UserRole.groupAdmin), [AdminTool.members]);
    expect(AdminTool.members.label, 'Members');
  });

  test('admin chips are Members through Settings in mockup order', () {
    expect(AdminTool.chipsFor(UserRole.admin), [
      AdminTool.members,
      AdminTool.home,
      AdminTool.notices,
      AdminTool.memories,
      AdminTool.notifications,
      AdminTool.settings,
    ]);
    expect(AdminTool.home.label, 'Home');
    expect(AdminTool.notices.label, 'Notices');
    expect(AdminTool.memories.label, 'Memories');
    expect(AdminTool.notifications.label, 'Notifications');
    expect(AdminTool.settings.label, 'Settings');
  });

  test('superAdmin adds Import CSV and Clear Data last', () {
    final chips = AdminTool.chipsFor(UserRole.superAdmin);
    expect(chips.length, 8);
    expect(chips.last, AdminTool.clearData);
    expect(chips[chips.length - 2], AdminTool.importCsv);
    expect(AdminTool.importCsv.label, 'Import CSV');
    expect(AdminTool.clearData.label, 'Clear Data');
  });
}
