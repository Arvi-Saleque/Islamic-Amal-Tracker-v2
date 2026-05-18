import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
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
    final l10n = AppLocalizations.of(context);

    final overall = ref.watch(homeOverallProgressProvider);
    final prayerAsync = ref.watch(homePrayerSummaryProvider);
    final amalAsync = ref.watch(homeAmalSummaryProvider);
    final streakAsync = ref.watch(homeStreakProvider);
    final insightIndex = ref.watch(homeInsightProvider);

    final isLoading = prayerAsync.isLoading || amalAsync.isLoading;
    final hasError = prayerAsync.hasError || amalAsync.hasError;

    final (completedTargets, totalTargets) = homeTargetCountsFrom(
      prayerAsync,
      amalAsync,
    );
    final streakDays = streakAsync.asData?.value ?? 0;

    // Adaptive fill colour based on final progress value.
    final arcFillColor = _arcColor(overall, tokens);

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
                  l10n.homeTodayJourneyTitle,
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

          // ── Arc ring (centred, animated) ──────────────────────────────────
          Center(
            child: SizedBox(
              width: 160,
              height: 160,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: isLoading ? 0.0 : overall),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (context, animValue, _) {
                  final animPercent = (animValue * 100).round();
                  return CustomPaint(
                    painter: _ProgressArcPainter(
                      progress: animValue,
                      fillColor: arcFillColor,
                      trackColor: tokens.cardBackgroundSoft,
                      strokeWidth: 14,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isLoading
                                ? '···'
                                : hasError
                                ? '—'
                                : '$animPercent%',
                            style: textTheme.headlineLarge?.copyWith(
                              color: (isLoading || hasError)
                                  ? tokens.textMuted
                                  : arcFillColor,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isLoading
                                ? l10n.homeProgressLoading
                                : hasError
                                ? l10n.homeProgressError
                                : totalTargets == 0
                                ? l10n.homeNoDataYet
                                : l10n.homeTargetsProgressCount(
                                    completedTargets,
                                    totalTargets,
                                  ),
                            style: textTheme.bodySmall?.copyWith(
                              color: tokens.textMuted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // ── 0-targets setup nudge ─────────────────────────────────────────
          if (!isLoading && !hasError && totalTargets == 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.homeProgressNoTargets,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.textMuted,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),

          // ── Motivational line ─────────────────────────────────────────────
          if (!hasError)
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
                    homeInsightText(l10n, insightIndex),
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textMuted,
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            )
          else
            Text(
              l10n.homeProgressError,
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
        ],
      ),
    );
  }

  /// Returns an adaptive fill colour for the arc ring.
  static Color _arcColor(double progress, AppThemeTokens tokens) {
    if (progress >= 0.8) return tokens.successColor;
    if (progress >= 0.5) return tokens.warningColor;
    if (progress > 0.0) {
      return progress < 0.3
          ? tokens.dangerColor.withValues(alpha: 0.75)
          : tokens.dangerColor;
    }
    return tokens.cardBackgroundSoft;
  }
}

// ─── Arc ring painter ─────────────────────────────────────────────────────────

/// Draws a 240° arc ring. The arc sweeps from the bottom-left (150° offset)
/// clockwise. The filled portion represents [progress] ∈ [0, 1].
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
  static const double _startDeg = 150.0;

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
  bool shouldRepaint(_ProgressArcPainter old) =>
      old.progress != progress ||
      old.fillColor != fillColor ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}
