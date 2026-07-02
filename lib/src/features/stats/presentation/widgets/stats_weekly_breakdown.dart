part of '../stats_screen.dart';

class StatsWeeklyBreakdown extends StatelessWidget {
  const StatsWeeklyBreakdown({
    required this.report,
    required this.sectionStats,
    super.key,
  });

  final PeriodStatsReport report;
  final List<StatsSectionStat> sectionStats;

  @override
  Widget build(BuildContext context) {
    final habitStats = sectionStats
        .where(
          (stat) =>
              stat.type != StatsSectionType.prayer &&
              stat.type != StatsSectionType.kaza,
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatsWeeklyPrayerCard(report: report),
        if (habitStats.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          WeeklyHabitsCard(habitStats: habitStats),
        ],
      ],
    );
  }
}

class WeeklyPrayerCard extends StatelessWidget {
  const WeeklyPrayerCard({
    required this.jamaatCount,
    required this.aloneCount,
    required this.stat,
    super.key,
  });

  final int jamaatCount;
  final int aloneCount;
  final StatsSectionStat stat;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = stat.type.accent(tokens);

    final totalPrayed = jamaatCount + aloneCount;

    return PremiumCard(
      accent: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(
                icon: stat.type.icon,
                accent: accent,
                size: AppIconSizes.action,
                iconSize: AppIconSizes.md,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stat.type.label(l10n),
                      style: textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stat.targetLabel == l10n.statsSeparate ||
                              stat.targetLabel.isEmpty
                          ? AppTimeFormatter.localizeDigits(
                                  stat.completedLabel,
                                  l10n.localeName,
                                ) +
                                l10n.statsPrayedSuffix
                          : AppTimeFormatter.localizeDigits(
                                  '${stat.completedLabel} / ${stat.targetLabel}',
                                  l10n.localeName,
                                ) +
                                l10n.statsCompletedSuffix,
                      style: textTheme.labelSmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              MiniValuePill(
                label: AppTimeFormatter.localizeDigits(
                  '${(stat.progress * 100).round()}%',
                  l10n.localeName,
                ),
                icon: Icons.trending_up_rounded,
                accent: accent,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(height: 1, color: tokens.borderColor),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.statsJamaatVersusAlone(l10n.statsJamaat, l10n.alone),
            style: textTheme.labelMedium?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (totalPrayed > 0)
            ClipRRect(
              borderRadius: BorderRadius.circular(tokens.pillRadius),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: [
                    if (jamaatCount > 0)
                      Expanded(
                        flex: jamaatCount,
                        child: ColoredBox(color: tokens.successColor),
                      ),
                    if (aloneCount > 0)
                      Expanded(
                        flex: aloneCount,
                        child: ColoredBox(color: accent),
                      ),
                  ],
                ),
              ),
            )
          else
            Container(
              height: 10,
              decoration: BoxDecoration(
                color: tokens.progressTrack,
                borderRadius: BorderRadius.circular(tokens.pillRadius),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              _IndicatorDot(
                color: tokens.successColor,
                label: AppTimeFormatter.localizeDigits(
                  '${l10n.statsJamaat}: $jamaatCount',
                  l10n.localeName,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              _IndicatorDot(
                color: accent,
                label: AppTimeFormatter.localizeDigits(
                  '${l10n.alone}: $aloneCount',
                  l10n.localeName,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class WeeklyHabitsCard extends StatelessWidget {
  const WeeklyHabitsCard({required this.habitStats, super.key});

  final List<StatsSectionStat> habitStats;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(
                icon: Icons.checklist_rounded,
                accent: tokens.reportsAccent,
                size: AppIconSizes.action,
                iconSize: AppIconSizes.md,
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                l10n.statsWeeklyRhythm,
                style: textTheme.titleSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < habitStats.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.lg),
            _HabitsRow(stat: habitStats[i]),
          ],
        ],
      ),
    );
  }
}

class _HabitsRow extends StatelessWidget {
  const _HabitsRow({required this.stat});

  final StatsSectionStat stat;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = stat.type.accent(tokens);

    return Row(
      children: [
        PremiumRoundIconBadge(
          icon: stat.type.icon,
          accent: accent,
          size: 40,
          iconSize: AppIconSizes.md,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      stat.type.label(l10n),
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    stat.targetLabel == l10n.statsSeparate ||
                            stat.targetLabel.isEmpty
                        ? AppTimeFormatter.localizeDigits(
                            stat.completedLabel,
                            l10n.localeName,
                          )
                        : AppTimeFormatter.localizeDigits(
                            '${stat.completedLabel} / ${stat.targetLabel}',
                            l10n.localeName,
                          ),
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              PremiumProgressBar(
                progress: stat.progress,
                accent: accent,
                height: 6,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          AppTimeFormatter.localizeDigits(
            '${(stat.progress * 100).round()}%',
            l10n.localeName,
          ),
          style: textTheme.bodyMedium?.copyWith(
            color: accent,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _IndicatorDot extends StatelessWidget {
  const _IndicatorDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class WeeklyKazaCard extends StatelessWidget {
  const WeeklyKazaCard({
    required this.lateCount,
    required this.kazaCount,
    required this.missCount,
    super.key,
  });

  final int lateCount;
  final int kazaCount;
  final int missCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.warningColor;

    return PremiumCard(
      accent: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(
                icon: Icons.history_rounded,
                accent: accent,
                size: AppIconSizes.action,
                iconSize: AppIconSizes.md,
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                l10n.statsLateKazaMiss,
                style: textTheme.titleSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _KazaCounterBadge(
                title: l10n.late,
                count: lateCount,
                color: tokens.warningColor,
              ),
              const SizedBox(width: AppSpacing.md),
              _KazaCounterBadge(
                title: l10n.kaza,
                count: kazaCount,
                color: tokens.reportsAccent,
              ),
              const SizedBox(width: AppSpacing.md),
              _KazaCounterBadge(
                title: l10n.missed,
                count: missCount,
                color: tokens.dangerColor,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KazaCounterBadge extends StatelessWidget {
  const _KazaCounterBadge({
    required this.title,
    required this.count,
    required this.color,
  });

  final String title;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Expanded(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: color.withValues(alpha: 0.12)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md,
            horizontal: AppSpacing.sm,
          ),
          child: Column(
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                AppTimeFormatter.localizeDigits(
                  count.toString(),
                  Localizations.localeOf(context).languageCode,
                ),
                style: textTheme.headlineMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
