import 'package:flutter/foundation.dart';

class MessagingLaunch {
  static final ValueNotifier<String?> conversationId = ValueNotifier<String?>(
    null,
  );

  static void open(String id) {
    conversationId.value = id;
  }

  static void clear() {
    conversationId.value = null;
  }
}
