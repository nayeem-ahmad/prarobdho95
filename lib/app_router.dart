import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'app_navigator.dart';
import 'models/membership_access.dart';
import 'screens/admin_import_screen.dart';
import 'screens/clear_data_screen.dart';
import 'screens/home_screen.dart';
import 'screens/membership_registration_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/pending_approval_screen.dart';
import 'screens/post_detail_screen.dart';
import 'screens/signin_screen.dart';
import 'screens/update_role_screen.dart';
import 'services/firebase_service.dart';
import 'services/membership_service.dart';
import 'theme/app_theme.dart';
import 'utils/app_paths.dart';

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

class AppRouterDelegate extends RouterDelegate<String>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<String> {
  AppRouterDelegate() {
    final user = FirebaseService.currentUser;
    _signedIn = user != null;
    _email = user?.email;
    AppNavigator.goPath = go;
    _bindProfile(user);
    _authSub = FirebaseService.auth.authStateChanges().listen((user) {
      _signedIn = user != null;
      _email = user?.email;
      _bindProfile(user);
      notifyListeners();
    });
  }

  @override
  final GlobalKey<NavigatorState> navigatorKey = AppNavigator.key;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;
  late bool _signedIn;
  bool _profileLoading = false;
  Map<String, dynamic>? _profile;
  String? _email;
  String _path = AppPaths.home;
  String _homePath = AppPaths.home;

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

  void go(String path) {
    final normalized = AppPaths.normalize(path);
    if (normalized == _path) {
      return;
    }
    _path = normalized;
    if (!AppPaths.keepsHomePath(normalized)) {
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
    if (identical(AppNavigator.goPath, go)) {
      AppNavigator.goPath = null;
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
      final postId = AppPaths.postIdFrom(_path);
      pages.add(
        MaterialPage<void>(
          key: const ValueKey('home'),
          child: HomeScreen(
            path: postId != null ? AppPaths.home : _homePath,
            onPathChanged: go,
          ),
        ),
      );
      if (AppPaths.showsNotifications(_path)) {
        pages.add(
          const MaterialPage<void>(
            key: ValueKey('notifications'),
            child: NotificationsScreen(),
          ),
        );
      } else if (postId != null) {
        pages.add(
          PostDetailPage(key: ValueKey('post-$postId'), postId: postId),
        );
      } else if (_path == AppPaths.adminImport) {
        pages.add(
          const MaterialPage<void>(
            key: ValueKey('admin-import'),
            child: AdminImportScreen(),
          ),
        );
      } else if (_path == AppPaths.updateRole) {
        pages.add(
          const MaterialPage<void>(
            key: ValueKey('update-role'),
            child: UpdateRoleScreen(),
          ),
        );
      } else if (_path == AppPaths.clearData) {
        pages.add(
          const MaterialPage<void>(
            key: ValueKey('clear-data'),
            child: ClearDataScreen(),
          ),
        );
      }
    }

    return Navigator(
      key: navigatorKey,
      pages: pages,
      onDidRemovePage: (page) {
        final key = page.key;
        if (key is ValueKey<String> && key.value.startsWith('post-')) {
          final removedId = key.value.substring('post-'.length);
          if (AppPaths.postIdFrom(_path) == removedId) {
            go(AppPaths.home);
          }
          return;
        }
        if (key == const ValueKey('notifications') ||
            key == const ValueKey('admin-import') ||
            key == const ValueKey('update-role') ||
            key == const ValueKey('clear-data')) {
          go(_homePath);
        }
      },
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
