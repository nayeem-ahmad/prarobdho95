import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/post_text_background.dart';
import '../utils/feedback_markdown.dart';

class PostBackgroundCanvas extends StatelessWidget {
  const PostBackgroundCanvas({
    super.key,
    required this.background,
    required this.text,
    this.aspectRatio = 4 / 5,
    this.maxLines = 8,
    this.child,
  });

  final PostTextBackground background;
  final String text;
  final double aspectRatio;
  final int? maxLines;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final preset = background.preset;
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CustomPaint(
          key: const Key('post-bg-canvas'),
          painter: PostBackgroundPainter(background),
          child: SizedBox.expand(
            child: Center(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: child ??
                    Text(
                      FeedbackMarkdown.plainText(text),
                      textAlign: TextAlign.center,
                      maxLines: maxLines,
                      overflow: maxLines == null
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      style: TextStyle(
                        color: preset.foreground,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PostBackgroundPainter extends CustomPainter {
  PostBackgroundPainter(this.background);

  final PostTextBackground background;

  @override
  void paint(Canvas canvas, Size size) {
    final preset = background.preset;
    final rect = Offset.zero & size;
    if (background.kind == PostTextBackgroundKind.color) {
      canvas.drawRect(rect, Paint()..color = preset.color);
      return;
    }
    switch (background.id) {
      case 'sunrise':
        _sunrise(canvas, size);
      case 'night-sky':
        _nightSky(canvas, size);
      case 'clay-mesh':
        _mesh(canvas, size, const Color(0xFF9A3412), const Color(0xFFF3E0D4));
      case 'gold-rays':
        _rays(canvas, size);
      case 'batch-95':
        _batch95(canvas, size);
      case 'waves':
        _waves(canvas, size);
      case 'diagonals':
        _diagonals(canvas, size);
      case 'glow':
        _glow(canvas, size);
      default:
        canvas.drawRect(rect, Paint()..color = preset.color);
    }
  }

  void _sunrise(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1B2A4A), Color(0xFFC9A227), Color(0xFF9A3412)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, paint);
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.72),
      size.width * 0.22,
      Paint()..color = const Color(0xFFFFE08A),
    );
  }

  void _nightSky(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0F172A));
    final star = Paint()..color = const Color(0xFFC9A227);
    for (var i = 0; i < 36; i++) {
      final x = ((i * 73) % 100) / 100 * size.width;
      final y = ((i * 47) % 100) / 100 * size.height;
      canvas.drawCircle(Offset(x, y), i.isEven ? 1.6 : 1.1, star);
    }
  }

  void _mesh(Canvas canvas, Size size, Color fill, Color line) {
    canvas.drawRect(Offset.zero & size, Paint()..color = fill);
    final paint = Paint()
      ..color = line.withValues(alpha: 0.28)
      ..strokeWidth = 1;
    const step = 28.0;
    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _rays(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF1B2A4A));
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = const Color(0xFFC9A227).withValues(alpha: 0.35)
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      canvas.drawLine(
        center,
        center + Offset(math.cos(angle), math.sin(angle)) * size.longestSide,
        paint,
      );
    }
  }

  void _batch95(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF9A3412));
    final painter = TextPainter(
      text: TextSpan(
        text: '95',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.14),
          fontSize: size.shortestSide * 0.55,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(
        (size.width - painter.width) / 2,
        (size.height - painter.height) / 2,
      ),
    );
  }

  void _waves(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFC2410C));
    final paint = Paint()
      ..color = const Color(0xFF9A3412).withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;
    for (var band = 0; band < 4; band++) {
      final path = Path()..moveTo(0, size.height * (0.3 + band * 0.16));
      for (var x = 0.0; x <= size.width; x += 8) {
        final y = size.height * (0.3 + band * 0.16) +
            math.sin((x / size.width) * math.pi * 2 + band) * 18;
        path.lineTo(x, y);
      }
      path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  void _diagonals(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF9A3412));
    final paint = Paint()
      ..color = const Color(0xFFC9A227).withValues(alpha: 0.28)
      ..strokeWidth = 16;
    for (var i = -6; i < 14; i++) {
      final x = i * 36.0;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        paint,
      );
    }
  }

  void _glow(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: const [Color(0xFFF3E0D4), Color(0xFF3D5A6C)],
        radius: 0.85,
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant PostBackgroundPainter oldDelegate) =>
      oldDelegate.background != background;
}
