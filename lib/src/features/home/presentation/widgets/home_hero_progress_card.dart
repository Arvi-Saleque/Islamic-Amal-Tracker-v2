import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../providers/home_dashboard_provider.dart';
import '../providers/home_insight_provider.dart';
import 'home_streak_chip.dart';

/// Overall today progress hero card — arc ring edition.
class HomeHeroProgressCard extends ConsumerWidget {
  const HomeHeroProgressCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final overall = ref.watch(homeOverallProgressProvider);
    final prayerAsync = ref.watch(homePrayerSummaryProvider);
    final amalAsync = ref.watch(homeAmalSummaryProvider);
    final streakAsync = ref.watch(homeStreakProvider);
    final insight = ref.watch(homeInsightProvider);

    final percent = (overall * 100).round();
    final (completedTargets, totalTargets) = homeTargetCountsFrom(
      prayerAsync,
      amalAsync,
    );
    final streakDays = streakAsync.asData?.value ?? 0;

    return PremiumCard(
      accent: tokens.reportsAccent,
      glow: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Title row ─────────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Text(
                  "Today's Journey",
                  style: textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              HomeStreakChip(streakDays: streakDays),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Arc ring (centred) ────────────────────────────────────────────
          Center(
            child: SizedBox(
              width: 160,
              height: 160,
              child: CustomPaint(
                painter: _ProgressArcPainter(
                  progress: overall,
                  fillColor: tokens.successColor,
                  trackColor: tokens.cardBackgroundSoft,
                  strokeWidth: 14,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$percent%',
                        style: textTheme.headlineLarge?.copyWith(
                          color: tokens.successColor,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        totalTargets == 0
                            ? 'No targets yet'
                            : '$completedTargets of $totalTargets',
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textMuted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Motivational line ─────────────────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.format_quote_rounded,
                size: AppIconSizes.xs,
                color: tokens.textMuted,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  insight.text,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textMuted,
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Arc ring painter ─────────────────────────────────────────────────────────

/// Draws a 240° arc ring. The arc sweeps from the bottom-left (−210° from
/// positive x-axis = 150° offset) clockwise, 240° total sweep.
/// The filled portion represents [progress] ∈ [0, 1].
class _ProgressArcPainter extends CustomPainter {
  const _ProgressArcPainter({
    required this.progress,
    required this.fillColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color fillColor;
  final Color trackColor;
  final double strokeWidth;

  static const double _sweepDeg = 240.0;
  static const double _startDeg = 150.0; // starts at bottom-left

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final startRad = _toRad(_startDeg);
    final sweepRad = _toRad(_sweepDeg);

    // Track (full 240° in muted colour)
    canvas.drawArc(rect, startRad, sweepRad, false, trackPaint);

    // Fill (progress × 240° in accent colour)
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      canvas.drawArc(rect, startRad, sweepRad * clamped, false, fillPaint);
    }
  }

  static double _toRad(double degrees) => degrees * math.pi / 180.0;

  @override
  bool shouldRepaint(_ProgressArcPainter old) =>
      old.progress != progress ||
      old.fillColor != fillColor ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}
