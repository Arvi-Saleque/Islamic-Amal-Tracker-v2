part of '../../stats_screen.dart';

class PeriodComparisonCard extends StatelessWidget {
  const PeriodComparisonCard({
    required this.currentProgress,
    required this.previousProgress,
    required this.periodName,
    this.inProgress = false,
    super.key,
  });

  final double currentProgress;
  final double previousProgress;
  final String periodName;

  /// The current period is still running (today): being behind the whole
  /// previous one is shown as "so far", not as a drop (right after midnight
  /// it read "89% less progress than yesterday").
  final bool inProgress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    final diff = currentProgress - previousProgress;
    final diffPercent = (diff.abs() * 100).round();

    final Color outlineColor;
    final Color badgeColor;
    final IconData icon;
    final String message;

    if (diff > 0.005) {
      outlineColor = tokens.primaryAccent;
      badgeColor = tokens.success;
      icon = Icons.trending_up_rounded;
      message = AppTimeFormatter.localizeDigits(
        l10n.statsCompareImprovement(diffPercent.toString(), periodName),
        l10n.localeName,
      );
    } else if (diff < -0.005 && inProgress) {
      outlineColor = tokens.borderColor;
      badgeColor = tokens.textMuted;
      icon = Icons.schedule_rounded;
      message = AppTimeFormatter.localizeDigits(
        l10n.statsCompareSoFar(
          (currentProgress * 100).round().toString(),
          (previousProgress * 100).round().toString(),
          periodName,
        ),
        l10n.localeName,
      );
    } else if (diff < -0.005) {
      outlineColor = tokens.primaryAccent;
      badgeColor = tokens.dangerColor;
      icon = Icons.trending_down_rounded;
      message = AppTimeFormatter.localizeDigits(
        l10n.statsCompareDecline(diffPercent.toString(), periodName),
        l10n.localeName,
      );
    } else {
      outlineColor = tokens.borderColor;
      badgeColor = tokens.textMuted;
      icon = Icons.trending_flat_rounded;
      message = l10n.statsCompareEqual(periodName);
    }

    return PremiumCard(
      accent: outlineColor,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xs + 2),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(color: badgeColor.withValues(alpha: 0.2)),
            ),
            child: Icon(icon, size: 20, color: badgeColor),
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
                    fontWeight: FontWeight.w700,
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
