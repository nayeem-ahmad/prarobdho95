import 'package:flutter/foundation.dart';

import '../app_navigator.dart';
import 'app_paths.dart';

class MessagingLaunch {
  static final ValueNotifier<String?> conversationId = ValueNotifier<String?>(
    null,
  );

  static void open(String id) {
    conversationId.value = id;
    AppNavigator.go(AppPaths.conversation(id));
  }

  static void clear() {
    conversationId.value = null;
  }
}
