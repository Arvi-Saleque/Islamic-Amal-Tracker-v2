import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../providers/home_dashboard_provider.dart';

/// Today's Progress card — three mini arc rings for Prayer, Amal, and Dhikr.
class HomeHeroProgressCard extends ConsumerWidget {
  const HomeHeroProgressCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final overall = ref.watch(homeOverallProgressProvider);
    final prayerAsync = ref.watch(homePrayerSummaryProvider);
    final amalAsync = ref.watch(homeAmalSummaryProvider);
    final dhikrAsync = ref.watch(homeDhikrSummaryProvider);

    final prayerData = prayerAsync.asData?.value;
    final amalData = amalAsync.asData?.value;
    final dhikrData = dhikrAsync.asData?.value;

    final prayerCompleted = prayerData?.completed ?? 0;
    final prayerTotal = prayerData?.total ?? 5;
    final amalCompleted = amalData?.completed ?? 0;
    final amalTotal = amalData?.total ?? 0;
    final dhikrCompleted = dhikrData?.completedItems ?? 0;
    final dhikrTotal = dhikrData?.totalItems ?? 0;

    final stepsCompleted = prayerCompleted + amalCompleted + dhikrCompleted;
    final overallPct = (overall * 100).round();

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Title row ──────────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.homeTodayProgressTitle,
                  style: textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                'Overall $overallPct%',
                style: textTheme.labelMedium?.copyWith(
                  color: tokens.homeProgressAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Three mini rings ───────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _MiniRing(
                label: l10n.prayer,
                completed: prayerCompleted,
                total: prayerTotal == 0 ? 5 : prayerTotal,
                fillColor: tokens.prayerAccent,
                trackColor: tokens.cardBackgroundSoft,
              ),
              _MiniRing(
                label: l10n.amal,
                completed: amalCompleted,
                total: amalTotal == 0 ? 1 : amalTotal,
                fillColor: tokens.amalAccent,
                trackColor: tokens.cardBackgroundSoft,
              ),
              _MiniRing(
                label: l10n.dhikr,
                completed: dhikrCompleted,
                total: dhikrTotal == 0 ? 1 : dhikrTotal,
                fillColor: tokens.dhikrAccent,
                trackColor: tokens.cardBackgroundSoft,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // ── Bottom motivational line ───────────────────────────────────────
          Text(
            '✦ $stepsCompleted steps completed today  •  Keep going!  •',
            style: textTheme.labelSmall?.copyWith(
              color: tokens.textMuted,
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ─── Mini ring widget ─────────────────────────────────────────────────────────

class _MiniRing extends StatelessWidget {
  const _MiniRing({
    required this.label,
    required this.completed,
    required this.total,
    required this.fillColor,
    required this.trackColor,
  });

  final String label;
  final int completed;
  final int total;
  final Color fillColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final progress = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 76,
          height: 76,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: progress),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, animValue, _) {
              return CustomPaint(
                painter: _MiniArcPainter(
                  progress: animValue,
                  fillColor: fillColor,
                  trackColor: trackColor,
                  strokeWidth: 8,
                ),
                child: Center(
                  child: Text(
                    '$completed/$total',
                    style: textTheme.labelMedium?.copyWith(
                      color: fillColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

// ─── Mini arc painter ─────────────────────────────────────────────────────────

class _MiniArcPainter extends CustomPainter {
  const _MiniArcPainter({
    required this.progress,
    required this.fillColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color fillColor;
  final Color trackColor;
  final double strokeWidth;

  static const double _sweepDeg = 270.0;
  static const double _startDeg = 135.0;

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

    canvas.drawArc(rect, startRad, sweepRad, false, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      canvas.drawArc(rect, startRad, sweepRad * clamped, false, fillPaint);
    }
  }

  static double _toRad(double degrees) => degrees * math.pi / 180.0;

  @override
  bool shouldRepaint(_MiniArcPainter old) =>
      old.progress != progress ||
      old.fillColor != fillColor ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}
