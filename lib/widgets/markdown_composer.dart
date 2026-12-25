import 'package:flutter/material.dart';

import '../utils/feedback_markdown.dart';

class MarkdownComposer extends StatelessWidget {
  const MarkdownComposer({
    super.key,
    required this.controller,
    this.hint,
    this.maxLength = 4000,
    this.enabled = true,
    this.errorText,
    this.minLines = 4,
    this.maxLines = 8,
    this.fieldKey = const Key('feedback-description-field'),
    this.labelText = 'Description',
    this.border,
    this.style,
    this.textCapitalization = TextCapitalization.none,
    this.onChanged,
  });

  final TextEditingController controller;
  final String? hint;
  final int? maxLength;
  final bool enabled;
  final String? errorText;
  final int minLines;
  final int? maxLines;
  final Key fieldKey;
  final String? labelText;
  final InputBorder? border;
  final TextStyle? style;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;

  void _wrap(String left, String right) {
    FeedbackMarkdown.wrap(controller, left: left, right: right);
  }

  void _link() {
    FeedbackMarkdown.wrap(controller, left: '[', right: '](https://)');
    final afterText = controller.selection.baseOffset;
    controller.selection = TextSelection(
      baseOffset: afterText + 2,
      extentOffset: afterText + 10,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('markdown-bold'),
              tooltip: 'Bold',
              onPressed: enabled ? () => _wrap('**', '**') : null,
              icon: const Icon(Icons.format_bold),
            ),
            IconButton(
              key: const Key('markdown-italic'),
              tooltip: 'Italic',
              onPressed: enabled ? () => _wrap('*', '*') : null,
              icon: const Icon(Icons.format_italic),
            ),
            IconButton(
              key: const Key('markdown-list'),
              tooltip: 'List',
              onPressed: enabled
                  ? () => FeedbackMarkdown.toggleList(controller)
                  : null,
              icon: const Icon(Icons.format_list_bulleted),
            ),
            IconButton(
              key: const Key('markdown-link'),
              tooltip: 'Link',
              onPressed: enabled ? _link : null,
              icon: const Icon(Icons.link),
            ),
          ],
        ),
        TextField(
          key: fieldKey,
          controller: controller,
          minLines: minLines,
          maxLines: maxLines,
          maxLength: maxLength,
          enabled: enabled,
          style: style,
          textCapitalization: textCapitalization,
          onChanged: onChanged,
          decoration: InputDecoration(
            labelText: labelText,
            hintText: hint,
            errorText: errorText,
            border: border,
            enabledBorder: border,
            focusedBorder: border,
            disabledBorder: border,
          ),
        ),
      ],
    );
  }
}
