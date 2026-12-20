import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'utils/app_paths.dart';

class AppNavigator {
  static final key = GlobalKey<NavigatorState>();

  static void Function(String path)? goPath;
  static void Function(String path)? replacePath;

  static BuildContext? get context => key.currentContext;

  static NavigatorState? get state => key.currentState;

  static void go(String path) => goPath?.call(path);

  static void replace(String path) =>
      (replacePath ?? goPath)?.call(path);

  static void finishCompose(BuildContext context) {
    if (goPath != null) {
      replace(AppPaths.home);
      return;
    }
    Navigator.pop(context, true);
  }

  static void completeSignIn(BuildContext context) {
    if (goPath != null) {
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }
}
