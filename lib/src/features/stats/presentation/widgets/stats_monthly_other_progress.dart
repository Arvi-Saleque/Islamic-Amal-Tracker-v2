import 'package:flutter/material.dart';
import '../../../../core/localization/generated/app_localizations.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../data/stats_models.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class StatsMonthlyOtherProgress extends StatelessWidget {
  const StatsMonthlyOtherProgress({required this.report, super.key});

  final PeriodStatsReport report;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    // Calculate active days
    final now = DateTime.now();
    int activeDays = 0;

    final startOfDay = DateTime(now.year, now.month, now.day);
    final reportStart = DateTime(
      report.startDate.year,
      report.startDate.month,
      report.startDate.day,
    );
    final reportEnd = DateTime(
      report.endDate.year,
      report.endDate.month,
      report.endDate.day,
    );

    if (startOfDay.isBefore(reportStart)) {
      activeDays = 0;
    } else if (startOfDay.isAfter(reportEnd)) {
      activeDays = report.days.length;
    } else {
      activeDays = startOfDay.difference(reportStart).inDays + 1;
      if (activeDays > report.days.length) activeDays = report.days.length;
    }
    final activeDaysList = report.days.take(activeDays).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Text(
            l10n.statsOtherProgress,
            style: textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _OtherProgressCard(
                title: l10n.statsSectionDailyAmal,
                icon: Icons.checklist_rounded,
                accent: tokens.amalAccent,
                completed: activeDaysList.fold<int>(
                  0,
                  (sum, day) => sum + day.amalCompletedCount,
                ),
                target: activeDaysList.fold<int>(
                  0,
                  (sum, day) => sum + day.amalTargetCount,
                ),
                suffix: l10n.statsCompleted,
                l10n: l10n,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _OtherProgressCard(
                title: l10n.statsSectionDhikr,
                icon: Icons.fingerprint_rounded,
                accent: tokens.dhikrAccent,
                completed: activeDaysList.fold<int>(
                  0,
                  (sum, day) => sum + day.dhikrCompletedTotal,
                ),
                target: activeDaysList.fold<int>(
                  0,
                  (sum, day) => sum + day.dhikrTargetTotal,
                ),
                suffix: l10n.statsTimesRead,
                showProgressBar: false,
                l10n: l10n,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _OtherProgressCard(
                title: l10n.statsSectionReading,
                icon: Icons.menu_book_rounded,
                accent: tokens.readingAccent,
                completed: activeDaysList.fold<int>(
                  0,
                  (sum, day) => sum + day.readingCompletedPlanCount,
                ),
                target: activeDaysList.fold<int>(
                  0,
                  (sum, day) => sum + day.readingTotalPlanCount,
                ),
                suffix: l10n.statsCompleted,
                showProgressBar: false,
                l10n: l10n,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Builder(
                builder: (context) {
                  final kaffaraCompleted = activeDaysList.fold<int>(
                    0,
                    (sum, day) => sum + day.correctionCompletedCount,
                  );
                  final kaffaraTarget = activeDaysList.fold<int>(
                    0,
                    (sum, day) => sum + day.correctionTargetCount,
                  );
                  return _OtherProgressCard(
                    title: l10n.statsSectionReflectionAndKaffarah,
                    icon: Icons.psychology_rounded,
                    accent: tokens
                        .reflectionAccent, // Fallback if gunahAccent is missing
                    completed: kaffaraCompleted,
                    target: kaffaraTarget,
                    suffix: l10n.statsCompleted,
                    l10n: l10n,
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OtherProgressCard extends StatelessWidget {
  const _OtherProgressCard({
    required this.title,
    required this.icon,
    required this.accent,
    required this.completed,
    required this.target,
    this.suffix,
    this.subtitle,
    this.showProgressBar = true,
    required this.l10n,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final int completed;
  final int target;
  final String? suffix;
  final String? subtitle;
  final bool showProgressBar;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final progress = target > 0 ? completed / target : 0.0;

    // For Dhikr and Reading, we just show the completed count.
    final valueText = '$completed / $target ${suffix ?? ''}';

    final localizedValue = AppTimeFormatter.localizeDigits(
      valueText.trim(),
      l10n.localeName,
    );

    return PremiumCard(
      accent: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: AppIconSizes.sm),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            localizedValue,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.warningColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (showProgressBar) ...[
            const SizedBox(height: AppSpacing.sm),
            PremiumProgressBar(progress: progress, accent: accent, height: 4),
          ],
        ],
      ),
    );
  }
}
