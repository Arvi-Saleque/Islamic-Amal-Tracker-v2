part of '../../stats_screen.dart';

class PeriodComparisonCard extends StatelessWidget {
  const PeriodComparisonCard({
    required this.currentProgress,
    required this.previousProgress,
    required this.periodName,
    super.key,
  });

  final double currentProgress;
  final double previousProgress;
  final String periodName;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    final diff = currentProgress - previousProgress;
    final diffPercent = (diff.abs() * 100).round();

    final Color color;
    final IconData icon;
    final String message;

    if (diff > 0.005) {
      color = tokens.successColor;
      icon = Icons.trending_up_rounded;
      message = l10n.statsCompareImprovement(
        diffPercent.toString(),
        periodName,
      );
    } else if (diff < -0.005) {
      color = tokens.warningColor;
      icon = Icons.trending_down_rounded;
      message = l10n.statsCompareDecline(diffPercent.toString(), periodName);
    } else {
      color = tokens.textMuted;
      icon = Icons.trending_flat_rounded;
      message = l10n.statsCompareEqual(periodName);
    }

    return PremiumCard(
      accent: color,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xs + 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: 0.2)),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.bold,
                    height: AppLineHeights.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
