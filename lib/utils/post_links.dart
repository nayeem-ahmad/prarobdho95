import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'app_paths.dart';

class PostLinks {
  static const origin = 'https://prarobdho95.org';

  static String shareUrl(String postId) => '$origin${AppPaths.post(postId)}';

  static Future<void> copyOrShare(BuildContext context, String postId) async {
    final url = shareUrl(postId);
    if (kIsWeb) {
      await Clipboard.setData(ClipboardData(text: url));
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Link copied')));
      }
      return;
    }
    await SharePlus.instance.share(ShareParams(text: url));
  }
}
