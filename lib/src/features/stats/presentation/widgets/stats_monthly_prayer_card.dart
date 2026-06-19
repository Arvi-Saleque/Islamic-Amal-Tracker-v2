import 'package:flutter/material.dart';
import '../../../../core/localization/generated/app_localizations.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../data/stats_models.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class StatsMonthlyPrayerCard extends StatelessWidget {
  const StatsMonthlyPrayerCard({required this.report, super.key});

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

    // Targets
    final targetWaqt = activeDays * 5;
    final targetFard = activeDays * 17;
    final targetSunnah = activeDays * 12;

    // Completed
    final completedWaqt = activeDaysList.fold<int>(
      0,
      (sum, day) => sum + day.prayerCompletedCount,
    );
    final completedFard = activeDaysList.fold<int>(
      0,
      (sum, day) => sum + day.prayerFardCompletedRakats,
    );
    final completedSunnah = activeDaysList.fold<int>(
      0,
      (sum, day) => sum + day.prayerSunnahCompletedRakats,
    );

    // Progress
    final waqtProgress = targetWaqt > 0 ? completedWaqt / targetWaqt : 0.0;
    final fardProgress = targetFard > 0 ? completedFard / targetFard : 0.0;
    final sunnahProgress = targetSunnah > 0
        ? completedSunnah / targetSunnah
        : 0.0;

    // Breakdowns
    final jamaatCount = activeDaysList.fold<int>(
      0,
      (sum, day) => sum + day.prayerJamaatCount,
    );
    final aloneCount = activeDaysList.fold<int>(
      0,
      (sum, day) => sum + day.prayerAloneCount,
    );
    final lateKazaCount = activeDaysList.fold<int>(
      0,
      (sum, day) => sum + day.prayerLateKazaCount,
    );
    final missedCount = activeDaysList.fold<int>(
      0,
      (sum, day) => sum + day.prayerMissedCount,
    );

    return PremiumCard(
      accent: tokens.prayerAccent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.mosque_outlined,
                color: tokens.prayerAccent,
                size: AppIconSizes.md,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.statsPrayerMonthlySummary,
                  style: textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: tokens.prayerAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  AppTimeFormatter.localizeDigits(
                    l10n.statsDaysCount(activeDays),
                    l10n.localeName,
                  ),
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.prayerAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildDetailedProgress(
            context,
            label: l10n.statsWaqtRead,
            completed: completedWaqt,
            target: targetWaqt,
            suffix: l10n.statsWaqt,
            progress: waqtProgress,
            accent: tokens.prayerAccent,
            l10n: l10n,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _buildDetailedProgress(
                  context,
                  label: l10n.statsFardRakatLabel,
                  completed: completedFard,
                  target: targetFard,
                  progress: fardProgress,
                  accent: tokens.prayerAccent,
                  l10n: l10n,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _buildDetailedProgress(
                  context,
                  label: l10n.statsSunnahRakatLabel,
                  completed: completedSunnah,
                  target: targetSunnah,
                  progress: sunnahProgress,
                  accent: tokens.prayerAccent,
                  l10n: l10n,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            l10n.statsWaqtStatus,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildStatusBreakdown(
            context,
            tokens,
            l10n,
            jamaatCount,
            aloneCount,
            lateKazaCount,
            missedCount,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedProgress(
    BuildContext context, {
    required String label,
    required int completed,
    required int target,
    String? suffix,
    required double progress,
    required Color accent,
    required AppLocalizations l10n,
  }) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final percent = (progress * 100).round();

    final ratioText = '$completed / $target ${suffix ?? ''}'.trim();
    final localizedRatio = AppTimeFormatter.localizeDigits(
      ratioText,
      l10n.localeName,
    );
    final localizedPercent = AppTimeFormatter.localizeDigits(
      '$percent%',
      l10n.localeName,
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.labelMedium?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  localizedRatio,
                  style: textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                localizedPercent,
                style: textTheme.labelMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          PremiumProgressBar(progress: progress, accent: accent, height: 6),
        ],
      ),
    );
  }

  Widget _buildStatusBreakdown(
    BuildContext context,
    AppThemeTokens tokens,
    AppLocalizations l10n,
    int jamaatCount,
    int aloneCount,
    int lateKazaCount,
    int missedCount,
  ) {
    final total = jamaatCount + aloneCount + lateKazaCount + missedCount;

    final jamaatFlex = total == 0 ? 1 : jamaatCount;
    final aloneFlex = total == 0 ? 1 : aloneCount;
    final kazaFlex = total == 0 ? 1 : lateKazaCount;
    final missedFlex = total == 0 ? 1 : missedCount;

    return Column(
      children: [
        // The colorful bar
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: SizedBox(
            height: 8,
            child: Row(
              children: [
                Expanded(
                  flex: jamaatFlex,
                  child: Container(color: tokens.successColor),
                ),
                Expanded(
                  flex: aloneFlex,
                  child: Container(color: tokens.prayerAccent),
                ),
                Expanded(
                  flex: kazaFlex,
                  child: Container(color: tokens.warningColor),
                ),
                Expanded(
                  flex: missedFlex,
                  child: Container(color: tokens.dangerColor),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // The four chips
        Row(
          children: [
            Expanded(
              child: _StatusBox(
                label: l10n.statsJamaat,
                count: jamaatCount,
                icon: Icons.groups_rounded,
                color: tokens.successColor,
                l10n: l10n,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _StatusBox(
                label: l10n.statsSeparate,
                count: aloneCount,
                icon: Icons.person_rounded,
                color: tokens.prayerAccent,
                l10n: l10n,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _StatusBox(
                label: l10n.statsSectionKaza,
                count: lateKazaCount,
                icon: Icons.access_time_rounded,
                color: tokens.warningColor,
                l10n: l10n,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _StatusBox(
                label: l10n.statsMissed,
                count: missedCount,
                icon: Icons.close_rounded,
                color: tokens.dangerColor,
                l10n: l10n,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatusBox extends StatelessWidget {
  const _StatusBox({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
    required this.l10n,
  });

  final String label;
  final int count;
  final IconData icon;
  final Color color;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.sm,
        horizontal: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            AppTimeFormatter.localizeDigits(count.toString(), l10n.localeName),
            style: textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
