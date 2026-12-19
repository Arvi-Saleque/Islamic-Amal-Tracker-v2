import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The eight-pointed star (two squares, one turned 45°) used for surah,
/// juz and ayah numbers on the Quran screens.
class QuranStarBadge extends StatelessWidget {
  const QuranStarBadge({
    required this.label,
    required this.color,
    this.textStyle,
    this.size = 44,
    this.strokeWidth = 1.4,
    super.key,
  });

  final String label;
  final Color color;
  final TextStyle? textStyle;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: QuranStarPainter(color: color, strokeWidth: strokeWidth),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: textStyle,
          ),
        ),
      ),
    );
  }
}

/// Paints the star outline inside its box. [scale] is the share of the
/// box each square takes (0.55 leaves room for the turned corners).
class QuranStarPainter extends CustomPainter {
  const QuranStarPainter({
    required this.color,
    this.strokeWidth = 1.4,
    this.scale = 0.55,
    this.fill,
  });

  final Color color;
  final double strokeWidth;
  final double scale;
  final Color? fill;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * scale;
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: side,
      height: side,
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(side * 0.16));
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final fillPaint = fill == null ? null : (Paint()..color = fill!);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    for (final turn in const [0.0, math.pi / 4]) {
      canvas.save();
      canvas.rotate(turn);
      if (fillPaint != null) canvas.drawRRect(rrect, fillPaint);
      canvas.drawRRect(rrect, stroke);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(QuranStarPainter old) =>
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.scale != scale ||
      old.fill != fill;
}
