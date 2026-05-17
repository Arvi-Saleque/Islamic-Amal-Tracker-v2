import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reports_repository.dart';

class ReportPeriodCard extends StatelessWidget {
  const ReportPeriodCard({
    required this.title,
    required this.report,
    required this.color,
    super.key,
  });

  final String title;
  final PeriodReport report;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final percent = (report.ratio * 100).round();

    return PremiumCard(
      accent: color,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundBadge(
                icon: Icons.calendar_month_rounded,
                color: color,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: textTheme.titleLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          PremiumProgressBar(progress: report.ratio, color: color, height: 8),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              PremiumMetricChip(
                icon: Icons.check_circle_outline_rounded,
                accent: color,
                label: l10n.activeDays,
                value: '${report.activeDays}/${report.totalDays}',
              ),
              PremiumMetricChip(
                icon: Icons.timeline_rounded,
                accent: color,
                label: l10n.bestStretch,
                value: l10n.daysCount(report.bestStretch),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
