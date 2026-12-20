import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'app_navigator.dart';
import 'models/app_settings.dart';
import 'models/membership_access.dart';
import 'models/user_role.dart';
import 'screens/admin_import_screen.dart';
import 'screens/admin_member_form_loader.dart';
import 'screens/app_settings_screen.dart';
import 'screens/clear_data_screen.dart';
import 'screens/compose_notification_screen.dart';
import 'screens/create_post_screen.dart';
import 'screens/edit_home_screen.dart';
import 'screens/gallery_detail_screen.dart';
import 'screens/home_screen.dart';
import 'screens/insights_screen.dart';
import 'screens/manage_galleries_screen.dart';
import 'screens/manage_members_screen.dart';
import 'screens/manage_notices_screen.dart';
import 'screens/media_viewer_screen.dart';
import 'screens/member_form_screen.dart';
import 'screens/membership_registration_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/pending_approval_screen.dart';
import 'screens/pending_approvals_screen.dart';
import 'screens/post_detail_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/signin_screen.dart';
import 'screens/update_role_screen.dart';
import 'services/app_settings_service.dart';
import 'services/firebase_service.dart';
import 'services/membership_service.dart';
import 'theme/app_theme.dart';
import 'utils/app_paths.dart';
import 'utils/app_route.dart';

class AppRouteInformationParser extends RouteInformationParser<String> {
  @override
  Future<String> parseRouteInformation(
    RouteInformation routeInformation,
  ) async {
    return AppPaths.normalize(routeInformation.uri.path);
  }

  @override
  RouteInformation restoreRouteInformation(String configuration) {
    return RouteInformation(uri: Uri(path: configuration));
  }
}

class AppRouteInformationProvider extends PlatformRouteInformationProvider {
  AppRouteInformationProvider()
      : super(
          initialRouteInformation: RouteInformation(
            uri: Uri.parse(
              WidgetsBinding.instance.platformDispatcher.defaultRouteName,
            ),
          ),
        );

  bool replaceNext = false;

  @override
  void routerReportsNewRouteInformation(
    RouteInformation routeInformation, {
    RouteInformationReportingType type = RouteInformationReportingType.none,
  }) {
    super.routerReportsNewRouteInformation(
      routeInformation,
      type: replaceNext ? RouteInformationReportingType.neglect : type,
    );
    replaceNext = false;
  }
}

class AppRouterDelegate extends RouterDelegate<String>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<String> {
  AppRouterDelegate({AppRouteInformationProvider? routeProvider})
      : routeProvider = routeProvider ?? AppRouteInformationProvider() {
    final user = FirebaseService.currentUser;
    _signedIn = user != null;
    _email = user?.email;
    AppNavigator.goPath = go;
    AppNavigator.replacePath = replace;
    _bindProfile(user);
    _settingsSub = AppSettingsService.watch().listen((settings) {
      _settings = settings;
      notifyListeners();
    });
    _authSub = FirebaseService.auth.authStateChanges().listen((user) {
      _signedIn = user != null;
      _email = user?.email;
      _bindProfile(user);
      notifyListeners();
    });
  }

  final AppRouteInformationProvider routeProvider;

  @override
  final GlobalKey<NavigatorState> navigatorKey = AppNavigator.key;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;
  StreamSubscription<AppSettings>? _settingsSub;
  late bool _signedIn;
  bool _profileLoading = false;
  Map<String, dynamic>? _profile;
  String? _email;
  String _path = AppPaths.home;
  String _homePath = AppPaths.home;
  AppSettings _settings = AppSettings.defaults;

  bool get _isSuperAdmin {
    if (MembershipAccess.isSuperAdminEmail(_email)) return true;
    return UserRoleExtension.fromString(_profile?['role'] as String?) ==
        UserRole.superAdmin;
  }

  bool get _isAdmin {
    final role = UserRoleExtension.fromString(_profile?['role'] as String?);
    return _isSuperAdmin || role == UserRole.admin;
  }

  bool get _hasAdminAccess {
    final role = UserRoleExtension.fromString(_profile?['role'] as String?);
    return _isAdmin || role == UserRole.groupAdmin;
  }

  void _bindProfile(User? user) {
    _profileSub?.cancel();
    _profileSub = null;
    if (user == null) {
      _profile = null;
      _profileLoading = false;
      return;
    }
    _profileLoading = true;
    _profile = null;
    _profileSub = MembershipService.watchProfile(user.uid).listen(
      (doc) {
        _profile = doc.data();
        _profileLoading = false;
        notifyListeners();
      },
      onError: (_) {
        _profileLoading = false;
        notifyListeners();
      },
    );
  }

  @override
  String get currentConfiguration => _path;

  void go(String path) => _setPath(path, replace: false);

  void replace(String path) => _setPath(path, replace: true);

  void _setPath(String path, {required bool replace}) {
    final loc = AppLocation.parse(path);
    final normalized = loc.path;
    if (normalized == _path) {
      return;
    }
    routeProvider.replaceNext = replace;
    _path = normalized;
    if (!loc.keepsHomeTab) {
      _homePath = normalized;
    }
    notifyListeners();
  }

  @override
  Future<void> setNewRoutePath(String path) async {
    go(path);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    _settingsSub?.cancel();
    if (identical(AppNavigator.goPath, go)) {
      AppNavigator.goPath = null;
    }
    if (identical(AppNavigator.replacePath, replace)) {
      AppNavigator.replacePath = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Page<void>>[];
    final gate = MembershipAccess.gate(
      signedIn: _signedIn,
      profileLoading: _profileLoading,
      profile: _profile,
      email: _email,
    );

    if (gate == AccessGate.signIn) {
      pages.add(
        const MaterialPage<void>(key: ValueKey('login'), child: SignInScreen()),
      );
    } else if (gate == AccessGate.loading) {
      pages.add(
        const MaterialPage<void>(
          key: ValueKey('membership-loading'),
          child: _MembershipLoadingScreen(),
        ),
      );
    } else if (gate == AccessGate.register) {
      pages.add(
        MaterialPage<void>(
          key: const ValueKey('membership-register'),
          child: MembershipRegistrationScreen(
            initialName:
                (_profile?['displayName'] as String?) ??
                FirebaseService.currentUser?.displayName,
            initialStudentId: _profile?['studentId'] as String?,
            initialDepartment: _profile?['department'] as String?,
            rejectionReason: _profile?['rejectionReason'] as String?,
            onSubmit:
                ({
                  required studentId,
                  required displayName,
                  required department,
                }) async {
                  final uid = FirebaseService.currentUser?.uid;
                  if (uid == null) {
                    throw 'Sign in again to submit this request.';
                  }
                  await MembershipService.submitRegistration(
                    uid: uid,
                    studentId: studentId,
                    displayName: displayName,
                    department: department,
                  );
                },
            onSignOut: FirebaseService.signOut,
          ),
        ),
      );
    } else if (gate == AccessGate.pending) {
      pages.add(
        MaterialPage<void>(
          key: const ValueKey('membership-pending'),
          child: PendingApprovalScreen(
            displayName: (_profile?['displayName'] as String?) ?? '',
            studentId: (_profile?['studentId'] as String?) ?? '',
            department: (_profile?['department'] as String?) ?? '',
            onSignOut: FirebaseService.signOut,
          ),
        ),
      );
    } else {
      final requested = AppLocation.parse(_path);
      final loc = requested.resolveSignedIn(
        hasAdminAccess: _hasAdminAccess,
        isAdmin: _isAdmin,
        isSuperAdmin: _isSuperAdmin,
        messagingEnabled: _settings.messagingEnabled,
        canPost: _hasAdminAccess || _settings.membersCanPost,
      );
      if (loc.path != _path) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_path == requested.path) replace(loc.path);
        });
      }
      final homePath = loc.keepsHomeTab
          ? AppLocation.parse(_homePath).tabPath
          : loc.tabPath;
      pages.add(
        MaterialPage<void>(
          key: const ValueKey('home'),
          child: HomeScreen(
            path: homePath,
            onPathChanged: go,
          ),
        ),
      );
      pages.addAll(_overlayPages(loc));
    }

    return Navigator(
      key: navigatorKey,
      pages: pages,
      onDidRemovePage: (page) {
        final key = page.key;
        if (key is! ValueKey<String>) {
          return;
        }
        final value = key.value;
        final loc = AppLocation.parse(_path);
        if (value.startsWith('post-')) {
          final removedId = value.substring('post-'.length);
          if (loc.postId == removedId) {
            go(loc.parentPath);
          }
          return;
        }
        if (value.startsWith('album-media-') &&
            loc.overlay == AppOverlay.albumMedia) {
          go(loc.parentPath);
          return;
        }
        if (value.startsWith('album-') &&
            (loc.overlay == AppOverlay.album ||
                loc.overlay == AppOverlay.albumMedia)) {
          go(AppPaths.albums);
          return;
        }
        if (value.startsWith('admin-') && loc.overlay == AppOverlay.adminTool) {
          go(loc.parentPath);
          return;
        }
        if (value == 'notifications' ||
            value == 'profile' ||
            value == 'insights' ||
            value == 'compose') {
          if (loc.keepsHomeTab) {
            go(_homePath);
          }
        }
      },
    );
  }

  List<Page<void>> _overlayPages(AppLocation loc) {
    final pages = <Page<void>>[];
    if (loc.overlay == AppOverlay.adminTool) {
      pages.add(_adminToolPage(loc));
    }
    if (loc.albumId != null &&
        (loc.overlay == AppOverlay.album ||
            loc.overlay == AppOverlay.albumMedia)) {
      pages.add(
        MaterialPage<void>(
          key: ValueKey('album-${loc.albumId}'),
          child: GalleryByIdScreen(galleryId: loc.albumId!),
        ),
      );
    }
    if (loc.overlay == AppOverlay.albumMedia &&
        loc.albumId != null &&
        loc.mediaId != null) {
      pages.add(
        MaterialPage<void>(
          key: ValueKey(loc.albumMediaPageKey),
          child: AlbumMediaByIdScreen(
            albumId: loc.albumId!,
            mediaId: loc.mediaId!,
          ),
        ),
      );
    }
    if (loc.overlay == AppOverlay.post && loc.postId != null) {
      pages.add(
        PostDetailPage(
          key: ValueKey('post-${loc.postId}'),
          postId: loc.postId!,
        ),
      );
    }
    if (loc.overlay == AppOverlay.notifications) {
      pages.add(
        const MaterialPage<void>(
          key: ValueKey('notifications'),
          child: NotificationsScreen(),
        ),
      );
    }
    if (loc.overlay == AppOverlay.profile) {
      pages.add(
        const MaterialPage<void>(
          key: ValueKey('profile'),
          child: ProfileScreen(),
        ),
      );
    }
    if (loc.overlay == AppOverlay.insights) {
      pages.add(
        MaterialPage<void>(
          key: const ValueKey('insights'),
          child: InsightsScreen(
            onDepartmentSelected: (_) => go(AppPaths.directory),
            onHallSelected: (_) => go(AppPaths.directory),
            onProfessionSelected: (_) => go(AppPaths.directory),
            onDistrictSelected: (_) => go(AppPaths.directory),
            onCountrySelected: (_) => go(AppPaths.directory),
            onBloodGroupSelected: (_) => go(AppPaths.directory),
          ),
        ),
      );
    }
    if (loc.overlay == AppOverlay.compose) {
      pages.add(
        const MaterialPage<void>(
          key: ValueKey('compose'),
          child: CreatePostScreen(),
        ),
      );
    }
    return pages;
  }

  Page<void> _adminToolPage(AppLocation loc) {
    final segment = loc.adminSegment ?? '';
    if (segment == 'update-role') {
      return const MaterialPage<void>(
        key: ValueKey('admin-update-role'),
        child: UpdateRoleScreen(),
      );
    }
    if (segment == 'members/new') {
      return const MaterialPage<void>(
        key: ValueKey('admin-members-new'),
        child: MemberFormScreen(),
      );
    }
    if (segment.startsWith('members/') && segment != 'members/new') {
      final id = segment.substring('members/'.length);
      return MaterialPage<void>(
        key: ValueKey('admin-members-$id'),
        child: AdminMemberFormLoader(userId: id),
      );
    }
    final child = switch (segment) {
      'members' => const ManageMembersScreen(),
      'approvals' => const PendingApprovalsScreen(),
      'home' => const EditHomeScreen(),
      'notices' => const ManageNoticesScreen(),
      'albums' => const ManageGalleriesScreen(),
      'notifications' => const ComposeNotificationScreen(),
      'settings' => const AppSettingsScreen(),
      'import' => const AdminImportScreen(),
      'clear' => const ClearDataScreen(),
      _ => const ManageMembersScreen(),
    };
    return MaterialPage<void>(
      key: ValueKey('admin-$segment'),
      child: child,
    );
  }
}

class _MembershipLoadingScreen extends StatelessWidget {
  const _MembershipLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.primaryLighter,
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
