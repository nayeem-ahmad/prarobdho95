import 'package:flutter/material.dart';

enum PostTextBackgroundKind { color, template }

class PostBackgroundPreset {
  const PostBackgroundPreset({
    required this.kind,
    required this.id,
    required this.label,
    required this.color,
    required this.foreground,
  });

  final PostTextBackgroundKind kind;
  final String id;
  final String label;
  final Color color;
  final Color foreground;
}

class PostBackgroundCatalog {
  static const colors = [
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.color,
      id: 'terracotta',
      label: 'Terracotta',
      color: Color(0xFF9A3412),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.color,
      id: 'rust',
      label: 'Rust',
      color: Color(0xFFC2410C),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.color,
      id: 'navy',
      label: 'Navy',
      color: Color(0xFF1B2A4A),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.color,
      id: 'gold',
      label: 'Gold',
      color: Color(0xFFC9A227),
      foreground: Color(0xFF1F2937),
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.color,
      id: 'forest',
      label: 'Forest',
      color: Color(0xFF3F5D4A),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.color,
      id: 'charcoal',
      label: 'Charcoal',
      color: Color(0xFF1F2937),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.color,
      id: 'rose',
      label: 'Rose',
      color: Color(0xFF8B2E2E),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.color,
      id: 'teal',
      label: 'Teal',
      color: Color(0xFF3D5A6C),
      foreground: Colors.white,
    ),
  ];

  static const templates = [
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.template,
      id: 'sunrise',
      label: 'Sunrise',
      color: Color(0xFF1B2A4A),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.template,
      id: 'night-sky',
      label: 'Night sky',
      color: Color(0xFF0F172A),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.template,
      id: 'clay-mesh',
      label: 'Clay mesh',
      color: Color(0xFF9A3412),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.template,
      id: 'gold-rays',
      label: 'Gold rays',
      color: Color(0xFF1B2A4A),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.template,
      id: 'batch-95',
      label: 'Batch 95',
      color: Color(0xFF9A3412),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.template,
      id: 'waves',
      label: 'Waves',
      color: Color(0xFFC2410C),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.template,
      id: 'diagonals',
      label: 'Diagonals',
      color: Color(0xFF9A3412),
      foreground: Colors.white,
    ),
    PostBackgroundPreset(
      kind: PostTextBackgroundKind.template,
      id: 'glow',
      label: 'Glow',
      color: Color(0xFF3D5A6C),
      foreground: Colors.white,
    ),
  ];

  static List<PostBackgroundPreset> get all => [...colors, ...templates];

  static PostBackgroundPreset? byId(PostTextBackgroundKind kind, String id) {
    final list = kind == PostTextBackgroundKind.template ? templates : colors;
    for (final preset in list) {
      if (preset.id == id) return preset;
    }
    return null;
  }
}

class PostTextBackground {
  const PostTextBackground({required this.kind, required this.id});

  final PostTextBackgroundKind kind;
  final String id;

  static const maxChars = 120;

  static bool canApply({
    required String text,
    required int imageCount,
    required bool hasPoll,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || imageCount > 0 || hasPoll) return false;
    return trimmed.length <= maxChars;
  }

  static PostTextBackground? fromMap(dynamic raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final id = map['id']?.toString() ?? '';
    if (id.isEmpty) return null;
    final kind = map['kind']?.toString() == 'template'
        ? PostTextBackgroundKind.template
        : PostTextBackgroundKind.color;
    if (PostBackgroundCatalog.byId(kind, id) == null) return null;
    return PostTextBackground(kind: kind, id: id);
  }

  Map<String, dynamic> toMap() => {
        'kind': kind.name,
        'id': id,
      };

  PostBackgroundPreset get preset {
    return PostBackgroundCatalog.byId(kind, id) ??
        PostBackgroundCatalog.colors.first;
  }

  @override
  bool operator ==(Object other) =>
      other is PostTextBackground && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);
}
