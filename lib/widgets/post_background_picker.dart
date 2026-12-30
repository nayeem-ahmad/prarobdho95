import 'package:flutter/material.dart';

import '../models/post_text_background.dart';
import 'post_background_canvas.dart';

class PostBackgroundPicker extends StatelessWidget {
  const PostBackgroundPicker({
    super.key,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
  });

  final PostTextBackground? selected;
  final ValueChanged<PostTextBackground?> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ChoiceChip(
                key: const Key('post-bg-none'),
                label: const Text('None'),
                selected: selected == null,
                onSelected: enabled ? (_) => onSelected(null) : null,
              ),
              for (final preset in PostBackgroundCatalog.colors)
                _Swatch(
                  preset: preset,
                  selected: selected,
                  enabled: enabled,
                  onSelected: onSelected,
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final preset in PostBackgroundCatalog.templates)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _TemplateThumb(
                      preset: preset,
                      selected: selected,
                      enabled: enabled,
                      onSelected: onSelected,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.preset,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  final PostBackgroundPreset preset;
  final PostTextBackground? selected;
  final bool enabled;
  final ValueChanged<PostTextBackground?> onSelected;

  @override
  Widget build(BuildContext context) {
    final isSelected =
        selected?.kind == preset.kind && selected?.id == preset.id;
    return GestureDetector(
      key: Key('post-bg-${preset.id}'),
      onTap: enabled
          ? () => onSelected(
                PostTextBackground(kind: preset.kind, id: preset.id),
              )
          : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: preset.color,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? Colors.white : Colors.black26,
            width: isSelected ? 3 : 1,
          ),
          boxShadow: isSelected
              ? const [BoxShadow(color: Colors.black26, blurRadius: 4)]
              : null,
        ),
      ),
    );
  }
}

class _TemplateThumb extends StatelessWidget {
  const _TemplateThumb({
    required this.preset,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  final PostBackgroundPreset preset;
  final PostTextBackground? selected;
  final bool enabled;
  final ValueChanged<PostTextBackground?> onSelected;

  @override
  Widget build(BuildContext context) {
    final bg = PostTextBackground(kind: preset.kind, id: preset.id);
    final isSelected = selected == bg;
    return GestureDetector(
      key: Key('post-bg-${preset.id}'),
      onTap: enabled ? () => onSelected(bg) : null,
      child: Container(
        width: 72,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Colors.black12,
            width: isSelected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: CustomPaint(painter: PostBackgroundPainter(bg)),
      ),
    );
  }
}
