import 'dart:math' as math;
import 'package:flutter/material.dart';

class CircularProgressWithSparklePainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;
  final Color sparkleColor;
  final double strokeWidth;
  final double sparkleRadius;

  CircularProgressWithSparklePainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.sparkleColor,
    this.strokeWidth = 5.0,
    this.sparkleRadius = 3.5,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Draw track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // Draw progress arc
    if (progress > 0) {
      final progressPaint = Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        progressPaint,
      );

      // Draw sparkle at the end of the arc
      final angle = -math.pi / 2 + 2 * math.pi * progress.clamp(0.0, 1.0);
      final sparkleOffset = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );

      final sparklePaint = Paint()
        ..color = sparkleColor
        ..style = PaintingStyle.fill;

      canvas.drawCircle(sparkleOffset, sparkleRadius, sparklePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
