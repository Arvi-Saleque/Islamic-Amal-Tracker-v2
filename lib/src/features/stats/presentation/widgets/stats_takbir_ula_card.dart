part of '../stats_screen.dart';

/// Takbir-e-ula for the period on screen: prayers with it, days with all
/// five, and the 40-day streak as of today (the prayer page's own rule).
/// Only for a man with the jamaat split on, like the prayer page's card,
/// and only on one's own stats. Not part of the prayer % or the streak.
class StatsTakbirUlaCard extends ConsumerWidget {
  const StatsTakbirUlaCard({
    required this.startDate,
    required this.endDate,
    required this.mode,
    super.key,
  });

  final DateTime startDate;
  final DateTime endDate;
  final StatsViewMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final split = jamaatSplitApplies(
      ref.watch(prayerGenderProvider).value,
      ref.watch(prayerJamaatSplitProvider).value ?? false,
    );
    if (!split) return const SizedBox.shrink();

    final period = ref
        .watch(
          takbirUlaPeriodProvider((
            start: AppDateUtils.dateOnly(startDate),
            end: AppDateUtils.dateOnly(endDate),
          )),
        )
        .value;
    final today = AppDateUtils.dateOnly(DateTime.now());
    final streak = ref.watch(takbirUlaProgressProvider(today)).value;
    if (period == null || streak == null || period.prayerTotal == 0) {
      return const SizedBox.shrink();
    }

    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    String n(int value) =>
        AppTimeFormatter.localizeDigits('$value', l10n.localeName);
    final days = streak.streakDays;
    final accent = tokens.prayerAccent;

    return Padding(
      key: const ValueKey('stats-takbir-ula-card'),
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: tokens.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: tokens.borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  streak.reachedGoal
                      ? Icons.workspace_premium_rounded
                      : Icons.groups_rounded,
                  color: accent,
                  size: AppIconSizes.md,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    l10n.fardTakbirUla,
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  l10n.statsTakbirUlaStreak(n(days), n(takbirUlaGoalDays)),
                  style: textTheme.labelLarge?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (days / takbirUlaGoalDays).clamp(0.0, 1.0),
                minHeight: 6,
                color: accent,
                backgroundColor: tokens.cardBackgroundSoft,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.statsTakbirUlaPrayers(
                n(period.prayerCount),
                n(period.prayerTotal),
              ),
              style: textTheme.bodyMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (mode != StatsViewMode.today) ...[
              const SizedBox(height: 2),
              Text(
                l10n.statsTakbirUlaFullDays(
                  n(period.fullDays),
                  n(period.dayCount),
                ),
                style: textTheme.bodyMedium?.copyWith(color: tokens.textMuted),
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.takbirUlaCardRule,
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
