import 'package:flutter/material.dart';

import '../utils/app_links.dart';

class CopyLinkButton extends StatelessWidget {
  const CopyLinkButton({super.key, required this.path, this.color});

  final String path;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('copy-link'),
      tooltip: 'Copy link',
      icon: Icon(Icons.link, color: color),
      onPressed: () => AppLinks.copyOrShare(context, path),
    );
  }
}
