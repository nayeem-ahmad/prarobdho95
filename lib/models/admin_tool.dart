import 'user_role.dart';

enum AdminTool {
  members,
  home,
  notices,
  memories,
  notifications,
  settings,
  importCsv,
  clearData;

  String get label {
    switch (this) {
      case AdminTool.members:
        return 'Members';
      case AdminTool.home:
        return 'Home';
      case AdminTool.notices:
        return 'Notices';
      case AdminTool.memories:
        return 'Memories';
      case AdminTool.notifications:
        return 'Notifications';
      case AdminTool.settings:
        return 'Settings';
      case AdminTool.importCsv:
        return 'Import CSV';
      case AdminTool.clearData:
        return 'Clear Data';
    }
  }

  static const List<AdminTool> _adminChips = [
    AdminTool.members,
    AdminTool.home,
    AdminTool.notices,
    AdminTool.memories,
    AdminTool.notifications,
    AdminTool.settings,
  ];

  static List<AdminTool> chipsFor(UserRole role) {
    switch (role) {
      case UserRole.member:
        return const [];
      case UserRole.groupAdmin:
        return const [AdminTool.members];
      case UserRole.admin:
        return List<AdminTool>.from(_adminChips);
      case UserRole.superAdmin:
        return [
          ..._adminChips,
          AdminTool.importCsv,
          AdminTool.clearData,
        ];
    }
  }
}
