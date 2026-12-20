import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

class AppLinks {
  static const origin = 'https://prarobdho95.org';

  static String url(String path) => '$origin$path';

  static Future<void> copyOrShare(BuildContext context, String path) async {
    final shareUrl = url(path);
    if (kIsWeb) {
      await Clipboard.setData(ClipboardData(text: shareUrl));
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Link copied')));
      }
      return;
    }
    await SharePlus.instance.share(ShareParams(text: shareUrl));
  }
}
