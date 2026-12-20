import '../models/admin_tool.dart';
import 'app_route.dart';
import 'home_nav.dart';

/// Web path names for home tabs and overlay pages.
class AppPaths {
  static const home = '/';
  static const directory = '/directory';
  static const messages = '/messages';
  static const albums = '/albums';
  static const memories = '/memories';
  static const updates = '/updates';
  static const admin = '/admin';
  static const notifications = '/notifications';
  static const feedback = '/feedback';
  static const suggestions = '/suggestions';
  static const login = '/login';
  static const adminImportAlias = '/admin-import';
  static const adminImport = '/admin/import';
  static const updateRole = '/update-role';
  static const clearData = '/clear-data';
  static const adminClear = '/admin/clear';
  static const postsPrefix = '/posts/';
  static const profile = '/profile';
  static const insights = '/insights';
  static const compose = '/compose';
  static const adminMembers = '/admin/members';
  static const adminMemberNew = '/admin/members/new';
  static const adminApprovals = '/admin/approvals';
  static const adminHome = '/admin/home';
  static const adminNotices = '/admin/notices';
  static const adminAlbums = '/admin/albums';
  static const adminNotifications = '/admin/notifications';
  static const adminSettings = '/admin/settings';

  static const Set<String> adminOnly = {
    admin,
    adminImport,
    adminImportAlias,
    updateRole,
    clearData,
    adminClear,
    adminMembers,
    adminMemberNew,
    adminApprovals,
    adminHome,
    adminNotices,
    adminAlbums,
    adminNotifications,
    adminSettings,
  };

  static String normalize(String path) {
    var value = path.trim();
    final query = value.indexOf('?');
    if (query >= 0) {
      value = value.substring(0, query);
    }
    final hash = value.indexOf('#');
    if (hash >= 0) {
      value = value.substring(0, hash);
    }
    if (value.isEmpty) {
      return home;
    }
    if (!value.startsWith('/')) {
      value = '/$value';
    }
    if (value.length > 1 && value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }

  static String post(String id) => '$postsPrefix${Uri.encodeComponent(id)}';

  static String member(String id, {bool edit = false}) {
    final base = '$directory/${Uri.encodeComponent(id)}';
    return edit ? '$base/edit' : base;
  }

  static String conversation(String id) =>
      '$messages/${Uri.encodeComponent(id)}';

  static String album(String id) => '$albums/${Uri.encodeComponent(id)}';

  static String albumMedia(String albumId, String mediaId) =>
      '${album(albumId)}/media/${Uri.encodeComponent(mediaId)}';

  static String feedbackItem(String id) =>
      '$feedback/${Uri.encodeComponent(id)}';

  static String adminMember(String id) =>
      '$adminMembers/${Uri.encodeComponent(id)}';

  static String? postIdFrom(String path) => AppLocation.parse(path).postId;

  static String? memberIdFrom(String path) => AppLocation.parse(path).memberId;

  static String? conversationIdFrom(String path) =>
      AppLocation.parse(path).conversationId;

  static String? albumIdFrom(String path) => AppLocation.parse(path).albumId;

  static String? mediaIdFrom(String path) => AppLocation.parse(path).mediaId;

  static String? feedbackIdFrom(String path) =>
      AppLocation.parse(path).feedbackId;

  static String resolveSignedIn(
    String requestedPath, {
    required bool hasAdminAccess,
    bool isAdmin = false,
    bool isSuperAdmin = false,
    bool messagingEnabled = true,
    bool canPost = false,
  }) {
    return AppLocation.parse(requestedPath)
        .resolveSignedIn(
          hasAdminAccess: hasAdminAccess,
          isAdmin: isAdmin,
          isSuperAdmin: isSuperAdmin,
          messagingEnabled: messagingEnabled,
          canPost: canPost,
        )
        .path;
  }

  static bool showsNotifications(String path) =>
      AppLocation.parse(path).overlay == AppOverlay.notifications;

  static bool isStandaloneTool(String path) {
    final loc = AppLocation.parse(path);
    return loc.overlay == AppOverlay.adminTool && loc.keepsHomeTab;
  }

  static bool keepsHomePath(String path) =>
      AppLocation.parse(path).keepsHomeTab;

  static HomeNavTab homeTabFor(String path) => AppLocation.parse(path).tab;

  static String pathForHomeTab(HomeNavTab tab) {
    switch (tab) {
      case HomeNavTab.home:
        return home;
      case HomeNavTab.directory:
        return directory;
      case HomeNavTab.messages:
        return messages;
      case HomeNavTab.albums:
        return albums;
      case HomeNavTab.updates:
        return home;
      case HomeNavTab.feedback:
        return feedback;
      case HomeNavTab.admin:
        return admin;
      case HomeNavTab.post:
        return home;
    }
  }

  static String pathForAdminTool(AdminTool tool) {
    switch (tool) {
      case AdminTool.members:
        return adminMembers;
      case AdminTool.home:
        return adminHome;
      case AdminTool.notices:
        return adminNotices;
      case AdminTool.albums:
        return adminAlbums;
      case AdminTool.notifications:
        return adminNotifications;
      case AdminTool.settings:
        return adminSettings;
      case AdminTool.importCsv:
        return adminImport;
      case AdminTool.clearData:
        return adminClear;
      case AdminTool.exportDirectory:
        return admin;
    }
  }
}
