part of '../stats_screen.dart';

class StatsPartnerInfoCard extends StatelessWidget {
  const StatsPartnerInfoCard({
    required this.viewModel,
    required this.onRefresh,
    super.key,
  });

  final StatsViewModel viewModel;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final updatedAt = viewModel.lastUpdatedAt;

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          PremiumRoundIconBadge(
            icon: Icons.people_alt_rounded,
            accent: tokens.reportsAccent,
            size: AppIconSizes.summary,
            iconSize: AppIconSizes.md,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.statsViewingPartnerStats,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  updatedAt == null
                      ? viewModel.ownerName
                      : '${viewModel.ownerName} - ${l10n.statsUpdatedAt(_formatUpdatedAt(updatedAt, l10n.localeName))}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    height: AppLineHeights.normal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          PremiumCircleIconButton(
            icon: Icons.refresh_rounded,
            tooltip: l10n.statsRefreshPartnerStats,
            color: tokens.reportsAccent,
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}

class StatsPartnerMessageCard extends StatelessWidget {
  const StatsPartnerMessageCard({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return PremiumCard(
      accent: tokens.reportsAccent,
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: tokens.reportsAccent,
            size: AppIconSizes.lg,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
                height: AppLineHeights.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatUpdatedAt(DateTime updatedAt, String locale) {
  return AppTimeFormatter.localizeDigits(
    intl.DateFormat.yMMMd(locale).add_jm().format(updatedAt),
    locale,
  );
}
