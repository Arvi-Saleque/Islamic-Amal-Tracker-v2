part of '../stats_screen.dart';

class StatsDateNavigator extends StatelessWidget {
  const StatsDateNavigator({
    required this.report,
    required this.mode,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final PeriodStatsReport report;
  final StatsViewMode mode;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          PremiumCircleIconButton(
            icon: Icons.chevron_left_rounded,
            tooltip: _previousTooltip(mode, l10n),
            color: tokens.reportsAccent,
            onPressed: onPrevious,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              children: [
                Text(
                  _periodTitle(mode, report, l10n),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _periodSubtitle(mode, l10n),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          PremiumCircleIconButton(
            icon: Icons.chevron_right_rounded,
            tooltip: _nextTooltip(mode, l10n),
            color: tokens.reportsAccent,
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}
