import 'package:flutter/material.dart';

import '../models/post_image_layout.dart';

class PostLayoutPicker extends StatelessWidget {
  const PostLayoutPicker({
    super.key,
    required this.count,
    required this.selected,
    required this.onSelected,
  });

  final int count;
  final PostImageLayout selected;
  final ValueChanged<PostImageLayout> onSelected;

  @override
  Widget build(BuildContext context) {
    if (count < 2) return const SizedBox.shrink();
    final options = PostImageLayouts.optionsForCount(count);
    final current = selected.resolve(count);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final layout in options)
          ChoiceChip(
            key: Key('post-layout-${layout.name}'),
            label: Text(layout.label),
            selected: current == layout,
            onSelected: (_) => onSelected(layout),
          ),
      ],
    );
  }
}
