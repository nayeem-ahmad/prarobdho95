import 'package:flutter/material.dart';

import '../utils/directory_web_layout.dart';

/// 70/30 split of the *available* Directory pane (table | details).
class DirectoryMasterDetail extends StatelessWidget {
  const DirectoryMasterDetail({
    super.key,
    required this.list,
    required this.detail,
  });

  final Widget list;
  final Widget detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: DirectoryWebLayout.listFlex,
          child: list,
        ),
        const VerticalDivider(width: 1),
        Expanded(
          flex: DirectoryWebLayout.detailFlex,
          child: detail,
        ),
      ],
    );
  }
}
