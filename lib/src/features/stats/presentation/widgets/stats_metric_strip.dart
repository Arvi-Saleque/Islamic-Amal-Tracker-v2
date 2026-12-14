part of '../stats_screen.dart';

class StatsMetricStrip extends StatelessWidget {
  const StatsMetricStrip({required this.metrics, super.key});

  final List<Widget> metrics;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: metrics,
    );
  }
}

class StatsTodayGrid extends StatelessWidget {
  const StatsTodayGrid({required this.metrics, super.key});

  final List<Widget> metrics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = 2;
        final spacing = AppSpacing.md;
        final itemWidth = (constraints.maxWidth - spacing) / crossAxisCount;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final metric in metrics)
              SizedBox(width: itemWidth, child: metric),
          ],
        );
      },
    );
  }
}

class StatsQuickMetricGrid extends StatelessWidget {
  const StatsQuickMetricGrid({required this.stats, super.key});

  final List<StatsSectionStat> stats;

  @override
  Widget build(BuildContext context) {
    return StatsTodayGrid(
      metrics: [for (final stat in stats) StatsQuickMetricCard(stat: stat)],
    );
  }
}

class StatsQuickMetricCard extends StatelessWidget {
  const StatsQuickMetricCard({
    required this.stat,
    this.titleOverride,
    super.key,
  });

  final StatsSectionStat stat;
  final String? titleOverride;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = stat.type.accent(tokens);
    final isActive = stat.progress >= 0.8;

    return DecoratedBox(
      decoration: isActive
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card),
              boxShadow: context.lightShadows([
                BoxShadow(
                  color: accent.withValues(alpha: 0.22),
                  blurRadius: 10,
                  spreadRadius: 0,
                  offset: const Offset(0, 2),
                ),
              ]),
            )
          : const BoxDecoration(),
      child: PremiumCard(
        accent: accent,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: AppIconSizes.action,
                  height: AppIconSizes.action,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(
                    stat.type.icon,
                    color: accent,
                    size: AppIconSizes.md,
                  ),
                ),
                const Spacer(),
                Text(
                  AppTimeFormatter.localizeDigits(
                    '${(stat.progress * 100).round()}%',
                    l10n.localeName,
                  ),
                  style: textTheme.labelMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              titleOverride ?? stat.type.label(l10n),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppTimeFormatter.localizeDigits(
                stat.targetLabel == l10n.statsSeparate ||
                        stat.targetLabel.isEmpty
                    ? stat.completedLabel
                    : '${stat.completedLabel} / ${stat.targetLabel}',
                l10n.localeName,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            PremiumProgressBar(
              progress: stat.progress,
              accent: accent,
              height: 6,
            ),
          ],
        ),
      ),
    );
  }
}

class StatsSoftMetricTile extends StatelessWidget {
  const StatsSoftMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: accent, size: AppIconSizes.option),
            const SizedBox(width: AppSpacing.sm),
            Text(
              value,
              style: textTheme.labelLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                label,
                style: textTheme.labelMedium?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
