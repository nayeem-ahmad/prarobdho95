import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../utils/feedback_markdown.dart';

class PostMarkdown extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final int? maxLines;

  const PostMarkdown({
    super.key,
    required this.data,
    this.style,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    if (maxLines != null) {
      return Text(
        FeedbackMarkdown.plainText(data),
        style: style,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      );
    }

    return MarkdownBody(
      data: data,
      shrinkWrap: true,
      styleSheet: MarkdownStyleSheet(
        p: style,
        pPadding: EdgeInsets.zero,
      ),
    );
  }
}
