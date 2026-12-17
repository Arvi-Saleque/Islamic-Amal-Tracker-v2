part of '../stats_screen.dart';

/// Kaza still owed, from the kaza page's own trackers. Only reads: it does
/// not start the kaza set-up (that runs when the kaza page opens), so the
/// Stats page writes nothing.
final statsKazaPendingProvider = StreamProvider.autoDispose<int?>((ref) {
  return ref.watch(kazaRepositoryProvider).watchKazaTrackers().map((trackers) {
    if (trackers.isEmpty) return null;
    return trackers.fold<int>(0, (sum, tracker) => sum + tracker.pendingCount);
  });
});

/// Kaza owed, shown under the period view. Hidden for a friend's stats and
/// for someone who never used kaza.
class StatsKazaBalanceCard extends ConsumerWidget {
  const StatsKazaBalanceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(statsKazaPendingProvider).value;
    if (pending == null) return const SizedBox.shrink();

    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final allClear = pending <= 0;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Material(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const KazaScreen())),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: tokens.borderColor),
            ),
            child: Row(
              children: [
                Icon(
                  allClear ? Icons.check_circle_rounded : Icons.layers_rounded,
                  color: tokens.prayerAccent,
                  size: AppIconSizes.md,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        allClear ? l10n.kazaAllClear : l10n.kazaTotalPending,
                        style: textTheme.titleSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        allClear
                            ? l10n.kazaAllClearSubtitle
                            : l10n.kazaPendingPrayers(pending),
                        style: textTheme.bodyMedium?.copyWith(
                          color: tokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
