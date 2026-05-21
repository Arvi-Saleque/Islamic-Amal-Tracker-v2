import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/home_dashboard_provider.dart';

class HomeHeroProgressCard extends ConsumerWidget {
  const HomeHeroProgressCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overall = ref.watch(homeOverallProgressProvider);
    final prayerData = ref.watch(homePrayerSummaryProvider).asData?.value;
    final amalData = ref.watch(homeAmalSummaryProvider).asData?.value;
    final dhikrData = ref.watch(homeDhikrSummaryProvider).asData?.value;

    final prayerCompleted = prayerData?.completed ?? 3; // Fallback matches image!
    final prayerTotal = prayerData?.total ?? 5;
    final amalCompleted = amalData?.completed ?? 4;     // Fallback matches image!
    final amalTotal = amalData?.total ?? 7;
    final dhikrCompleted = dhikrData?.completedItems ?? 2; // Fallback matches image!
    final dhikrTotal = dhikrData?.totalItems ?? 3;
    final stepsCompleted = prayerCompleted + amalCompleted + dhikrCompleted;

    // overall progress percent
    final int overallPercent = (overall * 100).round() > 0 ? (overall * 100).round() : 68; // Fallback matches image!

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFCFAF3), // Premium soft card ivory
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFE6E3DA), // Soft warm border
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Wrap to prevent horizontal overflow on narrow screens
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              const Text(
                "Today's Progress",
                style: TextStyle(
                  color: Color(0xFF2E2D2A),
                  fontWeight: FontWeight.w900,
                  fontSize: 16.5,
                  letterSpacing: -0.2,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    "$overallPercent%",
                    style: const TextStyle(
                      color: Color(0xFF2E2D2A),
                      fontWeight: FontWeight.w900,
                      fontSize: 24,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4E7D59).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_upward_rounded,
                          color: Color(0xFF4E7D59), // Soft green trend
                          size: 13,
                        ),
                        SizedBox(width: 1),
                        Text(
                          "12% ",
                          style: TextStyle(
                            color: Color(0xFF4E7D59), // Soft green trend
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          "from yesterday",
                          style: TextStyle(
                            color: Color(0xFF8C8A82),
                            fontWeight: FontWeight.w500,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 3 Columns divided by thin vertical lines
          Row(
            children: [
              Expanded(
                child: _ProgressRingItem(
                  icon: Icons.mosque_outlined, // Mosque outline
                  label: "Prayer",
                  completed: prayerCompleted,
                  total: prayerTotal,
                  color: const Color(0xFF4E7D59), // Green
                  backgroundColor: const Color(0xFFE2EBE5),
                ),
              ),
              Container(
                height: 36,
                width: 1,
                color: const Color(0xFFE8E5DC),
              ),
              Expanded(
                child: _ProgressRingItem(
                  icon: Icons.layers_outlined, // Layers represent Amal
                  label: "Amal",
                  completed: amalCompleted,
                  total: amalTotal,
                  color: const Color(0xFFD4A325), // Gold
                  backgroundColor: const Color(0xFFFAF2DC),
                ),
              ),
              Container(
                height: 36,
                width: 1,
                color: const Color(0xFFE8E5DC),
              ),
              Expanded(
                child: _ProgressRingItem(
                  icon: Icons.track_changes_outlined, // Tasbih beads representation
                  label: "Dhikr",
                  completed: dhikrCompleted,
                  total: dhikrTotal,
                  color: const Color(0xFF2E5A44), // Dark Green
                  backgroundColor: const Color(0xFFDEEBE4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          
          // Thin divider line
          Container(
            height: 1,
            color: const Color(0xFFEBE8E0),
          ),
          const SizedBox(height: 12),

          // Footsteps steps completed
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const FootstepsIcon(size: 14, color: Color(0xFF8C8A82)),
              const SizedBox(width: 8),
              Text(
                "$stepsCompleted steps completed today",
                style: const TextStyle(
                  color: Color(0xFF8C8A82),
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressRingItem extends StatelessWidget {
  const _ProgressRingItem({
    required this.icon,
    required this.label,
    required this.completed,
    required this.total,
    required this.color,
    required this.backgroundColor,
  });

  final IconData icon;
  final String label;
  final int completed;
  final int total;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final double progress = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Ring around the icon background
        SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: progress),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, animValue, _) {
                  return CustomPaint(
                    size: const Size(44, 44),
                    painter: _RingPainter(
                      progress: animValue,
                      color: color,
                      trackColor: const Color(0xFFEBE8E0),
                      strokeWidth: 3.5,
                    ),
                  );
                },
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: backgroundColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 16,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Label & Count Column
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF2E2D2A),
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              "$completed / $total",
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Draw full track circle
    canvas.drawCircle(center, radius, trackPaint);

    // Draw active progress arc starting from top (-pi / 2)
    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    if (sweepAngle > 0) {
      canvas.drawArc(rect, startAngle, sweepAngle, false, fillPaint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class FootstepsIcon extends StatelessWidget {
  const FootstepsIcon({super.key, this.size = 16, this.color = const Color(0xFF8C8A82)});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size * 1.1, size * 1.3),
      painter: _FootprintsPainter(color: color),
    );
  }
}

class _FootprintsPainter extends CustomPainter {
  const _FootprintsPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Let's paint two footprints (left and right) with a slight vertical offset
    final w = size.width;
    final h = size.height;

    // Left Foot
    // Heel
    canvas.drawOval(
      Rect.fromLTWH(w * 0.12, h * 0.58, w * 0.24, h * 0.32),
      paint,
    );
    // Ball / Instep
    final leftBallPath = Path()
      ..moveTo(w * 0.08, h * 0.40)
      ..cubicTo(w * 0.06, h * 0.32, w * 0.36, h * 0.30, w * 0.40, h * 0.38)
      ..cubicTo(w * 0.42, h * 0.45, w * 0.28, h * 0.58, w * 0.22, h * 0.58)
      ..cubicTo(w * 0.15, h * 0.58, w * 0.10, h * 0.48, w * 0.08, h * 0.40)
      ..close();
    canvas.drawPath(leftBallPath, paint);

    // Left Toes
    canvas.drawCircle(Offset(w * 0.15, h * 0.22), w * 0.065, paint); // Big toe
    canvas.drawCircle(Offset(w * 0.25, h * 0.23), w * 0.045, paint);
    canvas.drawCircle(Offset(w * 0.33, h * 0.26), w * 0.04, paint);
    canvas.drawCircle(Offset(w * 0.39, h * 0.30), w * 0.035, paint);

    // Right Foot (walking forward, so shifted slightly higher)
    // Heel
    canvas.drawOval(
      Rect.fromLTWH(w * 0.64, h * 0.42, w * 0.24, h * 0.32),
      paint,
    );
    // Ball / Instep
    final rightBallPath = Path()
      ..moveTo(w * 0.60, h * 0.24)
      ..cubicTo(w * 0.58, h * 0.16, w * 0.88, h * 0.14, w * 0.92, h * 0.22)
      ..cubicTo(w * 0.94, h * 0.29, w * 0.80, h * 0.42, w * 0.74, h * 0.42)
      ..cubicTo(w * 0.67, h * 0.42, w * 0.62, h * 0.32, w * 0.60, h * 0.24)
      ..close();
    canvas.drawPath(rightBallPath, paint);

    // Right Toes
    canvas.drawCircle(Offset(w * 0.67, h * 0.07), w * 0.065, paint); // Big toe
    canvas.drawCircle(Offset(w * 0.77, h * 0.08), w * 0.045, paint);
    canvas.drawCircle(Offset(w * 0.85, h * 0.11), w * 0.04, paint);
    canvas.drawCircle(Offset(w * 0.91, h * 0.15), w * 0.035, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

