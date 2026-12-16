import 'package:flutter/widgets.dart';

class FeedbackMarkdown {
  static String plainText(String markdown) {
    var text = markdown;
    text = text.replaceAllMapped(
      RegExp(r'\[([^\]]+)\]\([^)]*\)'),
      (match) => match.group(1) ?? '',
    );
    text = text.replaceAll(RegExp(r'[*_#>`]+'), '');
    text = text.replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '');
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static void wrap(
    TextEditingController controller, {
    required String left,
    required String right,
  }) {
    final value = controller.value;
    final text = value.text;
    var start = value.selection.start;
    var end = value.selection.end;
    if (start < 0 || end < 0) {
      start = text.length;
      end = text.length;
    }
    if (end < start) {
      final swap = start;
      start = end;
      end = swap;
    }
    final selected = text.substring(start, end);
    final next = text.replaceRange(start, end, '$left$selected$right');
    final cursor = start + left.length + selected.length;
    controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }

  static void toggleList(TextEditingController controller) {
    final value = controller.value;
    final text = value.text;
    var offset = value.selection.baseOffset;
    if (offset < 0) {
      offset = text.length;
    }
    final lineStart = offset == 0 ? 0 : text.lastIndexOf('\n', offset - 1) + 1;
    if (text.startsWith('- ', lineStart)) {
      return;
    }
    final next = text.replaceRange(lineStart, lineStart, '- ');
    final cursor = offset + 2;
    controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}
