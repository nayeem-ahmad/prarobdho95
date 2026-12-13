import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'app_navigator.dart';
import 'screens/admin_import_screen.dart';
import 'screens/clear_data_screen.dart';
import 'screens/home_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/signin_screen.dart';
import 'screens/update_role_screen.dart';
import 'services/firebase_service.dart';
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
    _signedIn = FirebaseService.currentUser != null;
    AppNavigator.goPath = go;
    _authSub = FirebaseService.auth.authStateChanges().listen((user) {
      final signedIn = user != null;
      if (signedIn == _signedIn) {
        return;
      }
      _signedIn = signedIn;
      notifyListeners();
    });
  }

  @override
  final GlobalKey<NavigatorState> navigatorKey = AppNavigator.key;

  StreamSubscription<User?>? _authSub;
  late bool _signedIn;
  String _path = AppPaths.home;
  String _homePath = AppPaths.home;

  @override
  String get currentConfiguration => _path;

  void go(String path) {
    final normalized = AppPaths.normalize(path);
    if (normalized == _path) {
      return;
    }
    _path = normalized;
    if (!AppPaths.showsNotifications(normalized) &&
        !AppPaths.isStandaloneTool(normalized)) {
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
    if (identical(AppNavigator.goPath, go)) {
      AppNavigator.goPath = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Page<void>>[];

    if (!_signedIn) {
      pages.add(
        const MaterialPage<void>(
          key: ValueKey('login'),
          child: SignInScreen(),
        ),
      );
    } else {
      pages.add(
        MaterialPage<void>(
          key: const ValueKey('home'),
          child: HomeScreen(
            path: _homePath,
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
