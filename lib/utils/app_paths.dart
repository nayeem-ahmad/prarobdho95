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
  static const adminImport = '/admin-import';
  static const updateRole = '/update-role';
  static const clearData = '/clear-data';
  static const postsPrefix = '/posts/';

  static const Set<String> adminOnly = {
    admin,
    adminImport,
    updateRole,
    clearData,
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

  static String? postIdFrom(String path) {
    final normalized = normalize(path);
    if (!normalized.startsWith(postsPrefix)) {
      return null;
    }
    final rest = normalized.substring(postsPrefix.length);
    if (rest.isEmpty || rest.contains('/')) {
      return null;
    }
    final id = Uri.decodeComponent(rest);
    if (id.isEmpty || id == '.' || id == '..') {
      return null;
    }
    return id;
  }

  static String resolveSignedIn(
    String requestedPath, {
    required bool hasAdminAccess,
  }) {
    final path = normalize(requestedPath);
    final postId = postIdFrom(path);
    if (postId != null) {
      return post(postId);
    }
    switch (path) {
      case home:
      case directory:
      case messages:
      case albums:
      case notifications:
      case feedback:
        return path;
      case memories:
        return albums;
      case updates:
        return home;
      case suggestions:
        return feedback;
      case admin:
      case adminImport:
      case updateRole:
      case clearData:
        return hasAdminAccess ? path : home;
      case login:
        return home;
      default:
        return home;
    }
  }

  static bool showsNotifications(String path) =>
      normalize(path) == notifications;

  static bool isStandaloneTool(String path) {
    final normalized = normalize(path);
    return normalized == adminImport ||
        normalized == updateRole ||
        normalized == clearData;
  }

  static bool keepsHomePath(String path) {
    final normalized = normalize(path);
    return normalized == notifications || isStandaloneTool(normalized);
  }

  static HomeNavTab homeTabFor(String path) {
    switch (normalize(path)) {
      case directory:
        return HomeNavTab.directory;
      case messages:
        return HomeNavTab.messages;
      case albums:
      case memories:
        return HomeNavTab.albums;
      case updates:
        return HomeNavTab.home;
      case feedback:
      case suggestions:
        return HomeNavTab.feedback;
      case admin:
        return HomeNavTab.admin;
      default:
        return HomeNavTab.home;
    }
  }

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
}
