import 'package:flutter/material.dart';

import 'app_links.dart';
import 'app_paths.dart';

class PostLinks {
  static const origin = AppLinks.origin;

  static String shareUrl(String postId) => AppLinks.url(AppPaths.post(postId));

  static Future<void> copyOrShare(BuildContext context, String postId) {
    return AppLinks.copyOrShare(context, AppPaths.post(postId));
  }
}
