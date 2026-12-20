import 'app_paths.dart';
import 'home_nav.dart';

enum AppOverlay {
  none,
  notifications,
  profile,
  insights,
  compose,
  post,
  album,
  albumMedia,
  adminTool,
}

class AppLocation {
  const AppLocation({
    required this.path,
    required this.tab,
    this.overlay = AppOverlay.none,
    this.memberId,
    this.memberEdit = false,
    this.conversationId,
    this.albumId,
    this.mediaId,
    this.feedbackId,
    this.postId,
    this.adminSegment,
    this.keepsHomeTab = false,
  });

  final String path;
  final HomeNavTab tab;
  final AppOverlay overlay;
  final String? memberId;
  final bool memberEdit;
  final String? conversationId;
  final String? albumId;
  final String? mediaId;
  final String? feedbackId;
  final String? postId;
  final String? adminSegment;
  final bool keepsHomeTab;

  String get albumMediaPageKey =>
      'album-media-${albumId ?? ''}';

  String get tabPath {
    switch (overlay) {
      case AppOverlay.album:
      case AppOverlay.albumMedia:
        return AppPaths.albums;
      case AppOverlay.adminTool:
        return keepsHomeTab ? path : AppPaths.admin;
      case AppOverlay.post:
        return AppPaths.home;
      case AppOverlay.notifications:
      case AppOverlay.profile:
      case AppOverlay.insights:
      case AppOverlay.compose:
      case AppOverlay.none:
        return path;
    }
  }

  String get parentPath {
    if (overlay == AppOverlay.albumMedia && albumId != null) {
      return AppPaths.album(albumId!);
    }
    if (overlay == AppOverlay.album) {
      return AppPaths.albums;
    }
    if (overlay == AppOverlay.adminTool && !keepsHomeTab) {
      return AppPaths.admin;
    }
    if (overlay == AppOverlay.post) {
      return AppPaths.home;
    }
    if (memberId != null) {
      return AppPaths.directory;
    }
    if (conversationId != null) {
      return AppPaths.messages;
    }
    if (feedbackId != null) {
      return AppPaths.feedback;
    }
    return AppPaths.home;
  }

  static const _home = AppLocation(path: AppPaths.home, tab: HomeNavTab.home);

  static AppLocation parse(String path) {
    final normalized = AppPaths.normalize(path);
    switch (normalized) {
      case AppPaths.memories:
        return parse(AppPaths.albums);
      case AppPaths.suggestions:
        return parse(AppPaths.feedback);
      case AppPaths.updates:
        return _home;
      case AppPaths.login:
        return _home;
      case AppPaths.adminImportAlias:
        return parse(AppPaths.adminImport);
      case AppPaths.clearData:
        return parse(AppPaths.adminClear);
    }

    if (normalized == AppPaths.home) {
      return _home;
    }

    final parts = normalized.substring(1).split('/');
    return _fromParts(normalized, parts) ?? _home;
  }

  static AppLocation? _fromParts(String normalized, List<String> parts) {
    if (parts.isEmpty) {
      return _home;
    }
    switch (parts[0]) {
      case 'directory':
        return _directory(normalized, parts);
      case 'messages':
        return _messages(normalized, parts);
      case 'albums':
        return _albums(normalized, parts);
      case 'feedback':
        return _feedback(normalized, parts);
      case 'admin':
        return _admin(normalized, parts);
      case 'posts':
        return _post(normalized, parts);
      case 'notifications':
        if (parts.length != 1) return null;
        return const AppLocation(
          path: AppPaths.notifications,
          tab: HomeNavTab.home,
          overlay: AppOverlay.notifications,
          keepsHomeTab: true,
        );
      case 'profile':
        if (parts.length != 1) return null;
        return const AppLocation(
          path: AppPaths.profile,
          tab: HomeNavTab.home,
          overlay: AppOverlay.profile,
          keepsHomeTab: true,
        );
      case 'insights':
        if (parts.length != 1) return null;
        return const AppLocation(
          path: AppPaths.insights,
          tab: HomeNavTab.home,
          overlay: AppOverlay.insights,
          keepsHomeTab: true,
        );
      case 'compose':
        if (parts.length != 1) return null;
        return const AppLocation(
          path: AppPaths.compose,
          tab: HomeNavTab.home,
          overlay: AppOverlay.compose,
          keepsHomeTab: true,
        );
      case 'update-role':
        if (parts.length != 1) return null;
        return const AppLocation(
          path: AppPaths.updateRole,
          tab: HomeNavTab.home,
          overlay: AppOverlay.adminTool,
          adminSegment: 'update-role',
          keepsHomeTab: true,
        );
      default:
        return null;
    }
  }

  static AppLocation? _directory(String normalized, List<String> parts) {
    if (parts.length == 1) {
      return const AppLocation(
        path: AppPaths.directory,
        tab: HomeNavTab.directory,
      );
    }
    final id = _decodeId(parts[1]);
    if (id == null) return null;
    if (parts.length == 2) {
      return AppLocation(
        path: AppPaths.member(id),
        tab: HomeNavTab.directory,
        memberId: id,
      );
    }
    if (parts.length == 3 && parts[2] == 'edit') {
      return AppLocation(
        path: AppPaths.member(id, edit: true),
        tab: HomeNavTab.directory,
        memberId: id,
        memberEdit: true,
      );
    }
    return null;
  }

  static AppLocation? _messages(String normalized, List<String> parts) {
    if (parts.length == 1) {
      return const AppLocation(
        path: AppPaths.messages,
        tab: HomeNavTab.messages,
      );
    }
    if (parts.length != 2) return null;
    final id = _decodeId(parts[1]);
    if (id == null) return null;
    return AppLocation(
      path: AppPaths.conversation(id),
      tab: HomeNavTab.messages,
      conversationId: id,
    );
  }

  static AppLocation? _albums(String normalized, List<String> parts) {
    if (parts.length == 1) {
      return const AppLocation(
        path: AppPaths.albums,
        tab: HomeNavTab.albums,
      );
    }
    final albumId = _decodeId(parts[1]);
    if (albumId == null) return null;
    if (parts.length == 2) {
      return AppLocation(
        path: AppPaths.album(albumId),
        tab: HomeNavTab.albums,
        overlay: AppOverlay.album,
        albumId: albumId,
      );
    }
    if (parts.length == 4 && parts[2] == 'media') {
      final mediaId = _decodeId(parts[3]);
      if (mediaId == null) return null;
      return AppLocation(
        path: AppPaths.albumMedia(albumId, mediaId),
        tab: HomeNavTab.albums,
        overlay: AppOverlay.albumMedia,
        albumId: albumId,
        mediaId: mediaId,
      );
    }
    return null;
  }

  static AppLocation? _feedback(String normalized, List<String> parts) {
    if (parts.length == 1) {
      return const AppLocation(
        path: AppPaths.feedback,
        tab: HomeNavTab.feedback,
      );
    }
    if (parts.length != 2) return null;
    final id = _decodeId(parts[1]);
    if (id == null) return null;
    return AppLocation(
      path: AppPaths.feedbackItem(id),
      tab: HomeNavTab.feedback,
      feedbackId: id,
    );
  }

  static AppLocation? _admin(String normalized, List<String> parts) {
    if (parts.length == 1) {
      return const AppLocation(path: AppPaths.admin, tab: HomeNavTab.admin);
    }
    if (parts[1] == 'members') {
      if (parts.length == 2) {
        return const AppLocation(
          path: AppPaths.adminMembers,
          tab: HomeNavTab.admin,
          overlay: AppOverlay.adminTool,
          adminSegment: 'members',
        );
      }
      if (parts.length == 3 && parts[2] == 'new') {
        return const AppLocation(
          path: AppPaths.adminMemberNew,
          tab: HomeNavTab.admin,
          overlay: AppOverlay.adminTool,
          adminSegment: 'members/new',
        );
      }
      if (parts.length == 3) {
        final id = _decodeId(parts[2]);
        if (id == null) return null;
        return AppLocation(
          path: AppPaths.adminMember(id),
          tab: HomeNavTab.admin,
          overlay: AppOverlay.adminTool,
          adminSegment: 'members/$id',
        );
      }
      return null;
    }
    if (parts.length != 2) return null;
    const tools = {
      'approvals': AppPaths.adminApprovals,
      'home': AppPaths.adminHome,
      'notices': AppPaths.adminNotices,
      'albums': AppPaths.adminAlbums,
      'notifications': AppPaths.adminNotifications,
      'settings': AppPaths.adminSettings,
      'import': AppPaths.adminImport,
      'clear': AppPaths.adminClear,
    };
    final path = tools[parts[1]];
    if (path == null) return null;
    return AppLocation(
      path: path,
      tab: HomeNavTab.admin,
      overlay: AppOverlay.adminTool,
      adminSegment: parts[1],
    );
  }

  static AppLocation? _post(String normalized, List<String> parts) {
    if (parts.length != 2) return null;
    final id = _decodeId(parts[1]);
    if (id == null) return null;
    return AppLocation(
      path: AppPaths.post(id),
      tab: HomeNavTab.home,
      overlay: AppOverlay.post,
      postId: id,
    );
  }

  static String? _decodeId(String raw) {
    if (raw.isEmpty) return null;
    final id = Uri.decodeComponent(raw);
    if (id.isEmpty || id == '.' || id == '..') return null;
    return id;
  }

  AppLocation resolveSignedIn({
    required bool hasAdminAccess,
    bool isAdmin = false,
    bool isSuperAdmin = false,
    bool messagingEnabled = true,
    bool canPost = false,
  }) {
    if (tab == HomeNavTab.messages && !messagingEnabled) {
      return _home;
    }
    if (overlay == AppOverlay.compose && !canPost) {
      return _home;
    }
    if (overlay == AppOverlay.insights && !hasAdminAccess) {
      return const AppLocation(
        path: AppPaths.directory,
        tab: HomeNavTab.directory,
      );
    }
    if (tab == HomeNavTab.admin ||
        overlay == AppOverlay.adminTool && adminSegment == 'update-role') {
      if (!hasAdminAccess) {
        return _home;
      }
      if (overlay == AppOverlay.adminTool && adminSegment != 'update-role') {
        final segment = adminSegment ?? '';
        final admin = isAdmin || isSuperAdmin;
        final groupAdminMembers =
            segment == 'members' || segment.startsWith('members/');
        if (!admin && !groupAdminMembers) {
          return const AppLocation(path: AppPaths.admin, tab: HomeNavTab.admin);
        }
        if ((segment == 'import' || segment == 'clear') && !isSuperAdmin) {
          return const AppLocation(path: AppPaths.admin, tab: HomeNavTab.admin);
        }
      }
    }
    return this;
  }
}
