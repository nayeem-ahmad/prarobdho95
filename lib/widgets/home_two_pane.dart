import 'package:flutter/material.dart';

import '../utils/home_feed_layout.dart';

class HomeTwoPane extends StatelessWidget {
  final Widget feed;
  final Widget side;
  final double sideWidth;

  const HomeTwoPane({
    super.key,
    required this.feed,
    required this.side,
    this.sideWidth = HomeFeedLayout.sideColumnWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: feed),
        const VerticalDivider(width: 1, thickness: 1),
        SizedBox(
          width: sideWidth,
          child: side,
        ),
      ],
    );
  }
}
