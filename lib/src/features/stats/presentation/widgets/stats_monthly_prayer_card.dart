import 'package:flutter/material.dart';
import '../../../../core/localization/generated/app_localizations.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../data/stats_models.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class StatsMonthlyPrayerCard extends StatelessWidget {
  const StatsMonthlyPrayerCard({
    required this.report,
    super.key,
  });

  final PeriodStatsReport report;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    // Fard and Sunnah
    final fardProgress = report.prayerFardTargetRakats > 0
        ? report.prayerFardCompletedRakats / report.prayerFardTargetRakats
        : 0.0;
    final sunnahProgress = report.prayerSunnahTargetRakats > 0
        ? report.prayerSunnahCompletedRakats / report.prayerSunnahTargetRakats
        : 0.0;

    // Waqt
    final totalWaqt = report.days.fold<int>(0, (sum, day) => sum + day.prayerTargetCount);
    final waqtProgress =
        totalWaqt > 0 ? report.days.fold<int>(0, (sum, day) => sum + day.prayerCompletedCount) / totalWaqt : 0.0;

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
                  'নামাজের মাসিক হিসাব', // TODO localize
                  style: textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.bold,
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
                    '\${report.activeDays} দিন', // TODO localize
                    l10n.localeName,
                  ),
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.prayerAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildDetailedProgress(
            context,
            label: 'ওয়াক্ত পড়া', // TODO localize
            completed: report.days.fold<int>(0, (sum, day) => sum + day.prayerCompletedCount),
            target: totalWaqt,
            suffix: 'ওয়াক্ত', // TODO localize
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
                  label: 'ফরজ রাকাত', // TODO localize
                  completed: report.prayerFardCompletedRakats,
                  target: report.prayerFardTargetRakats,
                  progress: fardProgress,
                  accent: tokens.prayerAccent,
                  l10n: l10n,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _buildDetailedProgress(
                  context,
                  label: 'সুন্নত রাকাত', // TODO localize
                  completed: report.prayerSunnahCompletedRakats,
                  target: report.prayerSunnahTargetRakats,
                  progress: sunnahProgress,
                  accent: tokens.prayerAccent,
                  l10n: l10n,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'ওয়াক্তের অবস্থা', // TODO localize
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildStatusBreakdown(context, tokens, l10n),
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

    final ratioText = '\$completed / \$target \${suffix ?? ''}'.trim();
    final localizedRatio = AppTimeFormatter.localizeDigits(ratioText, l10n.localeName);
    final localizedPercent = AppTimeFormatter.localizeDigits('\$percent%', l10n.localeName);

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
              fontWeight: FontWeight.w500,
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
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                localizedPercent,
                style: textTheme.labelMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          PremiumProgressBar(
            progress: progress,
            accent: accent,
            height: 6,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBreakdown(
    BuildContext context,
    AppThemeTokens tokens,
    AppLocalizations l10n,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final total = report.prayerJamaatCount +
        report.prayerAloneCount +
        report.prayerLateKazaCount +
        report.prayerMissedCount;

    final jamaatFlex = total == 0 ? 1 : report.prayerJamaatCount;
    final aloneFlex = total == 0 ? 1 : report.prayerAloneCount;
    final kazaFlex = total == 0 ? 1 : report.prayerLateKazaCount;
    final missedFlex = total == 0 ? 1 : report.prayerMissedCount;

    return Column(
      children: [
        // The colorful bar
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: SizedBox(
            height: 8,
            child: Row(
              children: [
                Expanded(flex: jamaatFlex, child: Container(color: tokens.successColor)),
                Expanded(flex: aloneFlex, child: Container(color: tokens.prayerAccent)),
                Expanded(flex: kazaFlex, child: Container(color: tokens.warningColor)),
                Expanded(flex: missedFlex, child: Container(color: tokens.dangerColor)),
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
                label: 'জামাতে', // TODO localize
                count: report.prayerJamaatCount,
                icon: Icons.groups_rounded,
                color: tokens.successColor,
                l10n: l10n,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _StatusBox(
                label: 'একাকি', // TODO localize
                count: report.prayerAloneCount,
                icon: Icons.person_rounded,
                color: tokens.prayerAccent,
                l10n: l10n,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _StatusBox(
                label: 'কাযা / লেট', // TODO localize
                count: report.prayerLateKazaCount,
                icon: Icons.access_time_rounded,
                color: tokens.warningColor,
                l10n: l10n,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _StatusBox(
                label: 'মিসড', // TODO localize
                count: report.prayerMissedCount,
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
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
