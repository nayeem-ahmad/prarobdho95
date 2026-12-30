import 'package:flutter/material.dart';

import '../models/post_image_layout.dart';

class PostPhotoStrip extends StatelessWidget {
  const PostPhotoStrip({
    super.key,
    required this.images,
    required this.onRemove,
    required this.onReorder,
  });

  final List<PostDraftImage> images;
  final ValueChanged<int> onRemove;
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 88,
      child: ReorderableListView.builder(
        scrollDirection: Axis.horizontal,
        buildDefaultDragHandles: true,
        itemCount: images.length,
        onReorder: (oldIndex, newIndex) {
          if (newIndex > oldIndex) newIndex -= 1;
          onReorder(oldIndex, newIndex);
        },
        itemBuilder: (context, index) {
          final image = images[index];
          return Padding(
            key: ValueKey('draft-photo-$index-${image.url ?? image.bytes.hashCode}'),
            padding: const EdgeInsets.only(right: 8),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 80,
                    height: 80,
                    child: image.bytes != null
                        ? Image.memory(image.bytes!, fit: BoxFit.cover)
                        : Image.network(
                            image.url!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const ColoredBox(
                                color: Color(0xFFE5E7EB),
                                child: Icon(Icons.broken_image),
                              );
                            },
                          ),
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: Material(
                    color: Colors.black54,
                    shape: const CircleBorder(),
                    child: InkWell(
                      key: Key('post-photo-remove-$index'),
                      customBorder: const CircleBorder(),
                      onTap: () => onRemove(index),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.close, size: 14, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
