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
    this.customLabel,
    super.key,
  });

  final IconData icon;
  final Color color;
  final String title;
  final ProgressMetric metric;
  final String? customLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final percent = (metric.ratio * 100).round();

    final labelText = metric.total == 0
        ? l10n.noReportTarget
        : (customLabel ??
              l10n.reportMetricValue(
                _numberText(metric.completed),
                _numberText(metric.total),
              ));

    return PremiumCard(
      accent: color,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              PremiumRoundBadge(
                icon: icon,
                color: color,
                size: 32, // More compact badge for grid
              ),
              Text(
                '$percent%',
                style: textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            labelText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          PremiumProgressBar(
            progress: metric.ratio,
            color: color,
            height: 4, // Slimmer progress bar for compact look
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
