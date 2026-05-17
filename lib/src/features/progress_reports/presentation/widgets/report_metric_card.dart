import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reports_repository.dart';

class ReportMetricCard extends StatelessWidget {
  const ReportMetricCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.metric,
    super.key,
  });

  final IconData icon;
  final Color color;
  final String title;
  final ProgressMetric metric;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final percent = (metric.ratio * 100).round();

    return PremiumCard(
      accent: color,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          PremiumRoundBadge(icon: icon, color: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  metric.total == 0
                      ? l10n.noReportTarget
                      : l10n.reportMetricValue(
                          _numberText(metric.completed),
                          _numberText(metric.total),
                        ),
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                PremiumProgressBar(
                  progress: metric.ratio,
                  color: color,
                  height: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            '$percent%',
            style: textTheme.titleLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

String _numberText(double value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(1);
}
