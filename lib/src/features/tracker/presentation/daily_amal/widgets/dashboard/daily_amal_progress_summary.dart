import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../progress_reports/presentation/providers/reports_providers.dart';

class CircularProgressWithSparklePainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;
  final Color sparkleColor;

  CircularProgressWithSparklePainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.sparkleColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 5) / 2;

    // Draw track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0;
    canvas.drawCircle(center, radius, trackPaint);

    // Draw progress arc
    if (progress > 0) {
      final progressPaint = Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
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

      canvas.drawCircle(sparkleOffset, 3.5, sparklePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class DailyAmalProgressSummary extends ConsumerWidget {
  const DailyAmalProgressSummary({
    required this.completed,
    required this.total,
    this.nextItemTitle,
    super.key,
  });

  final int completed;
  final int total;
  final String? nextItemTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final progress = total == 0 ? 0.0 : completed / total;
    final percent = (progress * 100).round();

    // Fetch streak dynamically
    final reportsSummary = ref.watch(reportsSummaryProvider);
    final streakDays = reportsSummary.when(
      data: (summary) => summary.streak.currentDays,
      error: (e, s) => 0,
      loading: () => 0,
    );

    final isBengali = Localizations.localeOf(context).languageCode == 'bn';
    final completedLabel = l10n.completed;
    final completedLabelCapitalized = completedLabel.isNotEmpty
        ? completedLabel[0].toUpperCase() + completedLabel.substring(1)
        : '';
    final remainingLabel = l10n.widgetTimeRemainingPrefix;
    final streakLabel = isBengali ? 'স্ট্রিক' : 'Streak';
    final nextPrefix = isBengali ? 'পরবর্তী' : 'Next';
    final allCompletedText = isBengali ? 'সব আমল সম্পন্ন!' : 'All amals completed!';

    final remainingCount = (total - completed).clamp(0, total);

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: tokens.amalAccent.withValues(alpha: 0.15),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Main content with padding
          Padding(
            padding: EdgeInsets.all(tokens.cardPadding),
            child: Column(
              children: [
                // Top Row: Emblem, Text, Circular Progress
                Row(
                  children: [
                    // Mosque Emblem
                    Container(
                      width: 62,
                      height: 62,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.amalAccent.withValues(alpha: 0.08),
                        border: Border.all(
                          color: tokens.amalAccent.withValues(alpha: 0.15),
                          width: 1.5,
                        ),
                      ),
                      child: Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.checklist_rounded,
                              color: tokens.amalAccent,
                              size: 26,
                            ),
                            Positioned(
                              top: 6,
                              left: 8,
                              child: Icon(
                                Icons.star_rounded,
                                color: tokens.amalAccent.withValues(alpha: 0.5),
                                size: 6,
                              ),
                            ),
                            Positioned(
                              top: 10,
                              right: 8,
                              child: Icon(
                                Icons.star_rounded,
                                color: tokens.amalAccent.withValues(alpha: 0.5),
                                size: 8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md + 2),

                    // Title & Subtitle
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isBengali ? 'আজকের আমল' : "Today's Amal",
                            style: textTheme.titleLarge?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            isBengali
                                ? 'আজকে $totalটি আমল পরিকল্পনা করা হয়েছে'
                                : '$total items planned today',
                            style: textTheme.bodySmall?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Circular Progress
                    SizedBox(
                      width: 56,
                      height: 56,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(56, 56),
                            painter: CircularProgressWithSparklePainter(
                              progress: progress,
                              trackColor: tokens.amalAccent.withValues(alpha: 0.08),
                              progressColor: tokens.amalAccent,
                              sparkleColor: tokens.amalAccent,
                            ),
                          ),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$percent%',
                                style: textTheme.titleSmall?.copyWith(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                              Icon(
                                Icons.auto_awesome_rounded,
                                color: tokens.amalAccent,
                                size: 8,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Separator Line
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: tokens.cardBackgroundSoft,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),

                const SizedBox(height: 16),

                // Stats Row
                Row(
                  children: [
                    _buildStatColumn(
                      context: context,
                      label: completedLabelCapitalized,
                      value: '$completed/$total',
                      icon: Icons.check_circle_outline_rounded,
                      accent: tokens.successColor,
                      iconSize: 22,
                    ),
                    Container(
                      width: 1.5,
                      height: 48,
                      color: tokens.borderColor.withValues(alpha: 0.4),
                    ),
                    _buildStatColumn(
                      context: context,
                      label: remainingLabel,
                      value: '$remainingCount',
                      icon: Icons.hourglass_empty_rounded,
                      accent: tokens.warningColor,
                      iconSize: 19,
                    ),
                    Container(
                      width: 1.5,
                      height: 48,
                      color: tokens.borderColor.withValues(alpha: 0.4),
                    ),
                    _buildStatColumn(
                      context: context,
                      label: streakLabel,
                      value: l10n.daysCount(streakDays),
                      icon: Icons.local_fire_department_rounded,
                      accent: tokens.amalAccent,
                      iconSize: 19,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Footer Strip
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: tokens.amalAccent.withValues(alpha: 0.04),
              border: Border(
                top: BorderSide(
                  color: tokens.amalAccent.withValues(alpha: 0.08),
                  width: 1.5,
                ),
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(tokens.cardRadius - 1.5),
                bottomRight: Radius.circular(tokens.cardRadius - 1.5),
              ),
            ),
            child: Row(
              children: [
                // Sparkle Icon
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tokens.amalAccent.withValues(alpha: 0.08),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: tokens.amalAccent,
                    size: 14,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),

                // Next Item Text
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      children: [
                        TextSpan(
                          text: '$nextPrefix: ',
                          style: TextStyle(
                            color: tokens.amalAccent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        TextSpan(
                          text: nextItemTitle ?? allCompletedText,
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Chevron Arrow
                Icon(
                  Icons.chevron_right_rounded,
                  color: tokens.amalAccent,
                  size: 20,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn({
    required BuildContext context,
    required String label,
    required String value,
    required IconData icon,
    required Color accent,
    double iconSize = 18,
  }) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.08),
              border: Border.all(
                color: accent.withValues(alpha: 0.15),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              color: accent,
              size: iconSize,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
