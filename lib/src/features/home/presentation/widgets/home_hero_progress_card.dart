import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../providers/home_dashboard_provider.dart';

class HomeHeroProgressCard extends ConsumerWidget {
  const HomeHeroProgressCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final overallAsync = ref.watch(homeOverallProgressProvider);
    final overall = overallAsync.value ?? 0.0;
    final prayerAsync = ref.watch(homePrayerSummaryProvider);
    final amalAsync = ref.watch(homeAmalSummaryProvider);
    final dhikrAsync = ref.watch(homeDhikrSummaryProvider);
    final prayerData = prayerAsync.asData?.value;
    final amalData = amalAsync.asData?.value;
    final dhikrData = dhikrAsync.asData?.value;
    final yesterdayProgressAsync = ref.watch(yesterdayProgressProvider);
    final yesterdayProgress = yesterdayProgressAsync.asData?.value;

    final prayerCompleted = prayerData?.completed ?? 0;
    final prayerTotal = prayerData?.total ?? 0;
    final amalCompleted = amalData?.completed ?? 0;
    final amalTotal = amalData?.total ?? 0;
    final dhikrCompleted = dhikrData?.completedItems ?? 0;
    final dhikrTotal = dhikrData?.totalItems ?? 0;
    // Same count the stats screen shows for today (reading and reflection
    // included).
    final stepsCompleted =
        ref.watch(homeTodayCompletedStepsProvider) ??
        prayerCompleted + amalCompleted + dhikrCompleted;

    // overall progress percent
    final int overallPercent = (overall * 100).round();

    final double delta = yesterdayProgress != null
        ? overall - yesterdayProgress
        : 0.0;
    final isUp = delta > 0;
    final isDown = delta < 0;
    final isNeutral = delta == 0;
    final int deltaPercent = (delta * 100).abs().round();
    final trendColor = isUp
        ? tokens.successColor
        : (isDown ? tokens.warningColor : tokens.textPrimary);
    final trendBgColor = trendColor.withValues(alpha: 0.1);
    final trendIcon = isUp
        ? Icons.arrow_upward_rounded
        : (isDown ? Icons.arrow_downward_rounded : Icons.trending_flat_rounded);
    final trendIconKey = isUp
        ? const Key('home-progress-trend-up')
        : (isDown
              ? const Key('home-progress-trend-down')
              : const Key('home-progress-trend-neutral'));

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground, // Premium soft card ivory
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: tokens.borderColor, // Soft warm border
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
              Text(
                l10n.homeTodayProgressTitle,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16.5,
                  letterSpacing: -0.2,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (overallAsync.isLoading)
                    Container(
                      height: 24,
                      width: 50,
                      decoration: BoxDecoration(
                        color: tokens.dividerColor.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    )
                  else if (overallAsync.hasError)
                    Text(
                      "--",
                      style: TextStyle(
                        color: tokens.textMuted,
                        fontWeight: FontWeight.w700,
                        fontSize: 24,
                        height: 1.0,
                      ),
                    )
                  else
                    Text(
                      AppTimeFormatter.localizeDigits(
                        "$overallPercent%",
                        l10n.localeName,
                      ),
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 24,
                        height: 1.0,
                      ),
                    ),
                  const SizedBox(width: 8),
                  if (overallAsync.isLoading ||
                      yesterdayProgressAsync.isLoading)
                    Container(
                      height: 20,
                      width: 50,
                      decoration: BoxDecoration(
                        color: tokens.dividerColor.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    )
                  else if (overallAsync.hasError ||
                      yesterdayProgressAsync.hasError ||
                      yesterdayProgress == null)
                    const SizedBox.shrink()
                  else
                    Container(
                      key: const Key('home-progress-trend-badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: trendBgColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            trendIcon,
                            key: trendIconKey,
                            color: trendColor, // Soft green or amber trend
                            size: 13,
                          ),
                          const SizedBox(width: 1),
                          Text(
                            AppTimeFormatter.localizeDigits(
                              "$deltaPercent% ",
                              l10n.localeName,
                            ),
                            style: TextStyle(
                              color: trendColor, // Soft green or amber trend
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            l10n.homeProgressFromYesterday,
                            style: TextStyle(
                              color: tokens.textMuted,
                              fontWeight: FontWeight.w700,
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
                  label: l10n.homePrayerTitle,
                  completed: prayerCompleted,
                  total: prayerTotal,
                  isLoading: prayerAsync.isLoading,
                  hasError: prayerAsync.hasError,
                  color: tokens.prayer, // Green
                  backgroundColor: tokens.prayer.withValues(alpha: 0.12),
                  onTap: () => context.go('/prayer'),
                ),
              ),
              Container(height: 48, width: 1, color: tokens.dividerColor),
              Expanded(
                child: _ProgressRingItem(
                  icon: Icons.layers_outlined, // Layers represent Amal
                  label: l10n.amal,
                  completed: amalCompleted,
                  total: amalTotal,
                  isLoading: amalAsync.isLoading,
                  hasError: amalAsync.hasError,
                  color: tokens.amal, // Gold
                  backgroundColor: tokens.amal.withValues(alpha: 0.12),
                  onTap: () => context.go('/amal'),
                ),
              ),
              Container(height: 48, width: 1, color: tokens.dividerColor),
              Expanded(
                child: _ProgressRingItem(
                  icon: Icons
                      .track_changes_outlined, // Tasbih beads representation
                  label: l10n.dhikr,
                  completed: dhikrCompleted,
                  total: dhikrTotal,
                  isLoading: dhikrAsync.isLoading,
                  hasError: dhikrAsync.hasError,
                  color: tokens.dhikr, // Dark Green
                  backgroundColor: tokens.dhikr.withValues(alpha: 0.12),
                  onTap: () => context.go('/dhikr'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Thin divider line
          Container(height: 1, color: tokens.dividerColor),
          const SizedBox(height: 12),

          // Footsteps steps completed
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FootstepsIcon(size: 14, color: tokens.textMuted),
              const SizedBox(width: 8),
              Text(
                AppTimeFormatter.localizeDigits(
                  l10n.homeProgressStepsCompleted(stepsCompleted),
                  l10n.localeName,
                ),
                style: TextStyle(
                  color: tokens.textMuted,
                  fontWeight: FontWeight.w700,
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
    required this.onTap,
    this.isLoading = false,
    this.hasError = false,
  });

  final IconData icon;
  final String label;
  final int completed;
  final int total;
  final bool isLoading;
  final bool hasError;
  final Color color;
  final Color backgroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final double progress = total == 0
        ? 0.0
        : (completed / total).clamp(0.0, 1.0);

    return Material(
      color: tokens.cardBackground.withValues(alpha: 0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Ring around the icon background
              SizedBox(
                width: 50,
                height: 50,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: progress),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, animValue, _) {
                        return CustomPaint(
                          size: const Size(50, 50),
                          painter: _RingPainter(
                            progress: animValue,
                            color: color,
                            trackColor: tokens.dividerColor,
                            strokeWidth: 4.5,
                          ),
                        );
                      },
                    ),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: backgroundColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: color, size: 18),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Label & Count Column
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (isLoading)
                    SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: color,
                      ),
                    )
                  else if (hasError)
                    Text(
                      "-- / --",
                      style: TextStyle(
                        color: tokens.textMuted,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    )
                  else
                    Text(
                      AppTimeFormatter.localizeDigits(
                        "$completed / $total",
                        AppLocalizations.of(context).localeName,
                      ),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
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
  const FootstepsIcon({super.key, this.size = 16, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size * 1.1, size * 1.3),
      painter: _FootprintsPainter(color: color ?? context.tokens.textMuted),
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
