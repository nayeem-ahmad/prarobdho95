import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

class AppNavigator {
  static final key = GlobalKey<NavigatorState>();

  static void Function(String path)? goPath;

  static BuildContext? get context => key.currentContext;

  static NavigatorState? get state => key.currentState;

  static void go(String path) => goPath?.call(path);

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
