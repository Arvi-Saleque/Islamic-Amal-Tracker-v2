part of '../stats_screen.dart';

class StatsMetricStrip extends StatelessWidget {
  const StatsMetricStrip({required this.metrics, super.key});

  final List<Widget> metrics;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (var index = 0; index < metrics.length; index++) ...[
            if (index > 0) const SizedBox(width: AppSpacing.sm),
            metrics[index],
          ],
        ],
      ),
    );
  }
}

class StatsQuickMetricStrip extends StatelessWidget {
  const StatsQuickMetricStrip({required this.stats, super.key});

  final List<StatsSectionStat> stats;

  @override
  Widget build(BuildContext context) {
    return StatsMetricStrip(
      metrics: [for (final stat in stats) StatsQuickMetricCard(stat: stat)],
    );
  }
}

class StatsQuickMetricCard extends StatelessWidget {
  const StatsQuickMetricCard({required this.stat, super.key});

  final StatsSectionStat stat;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = stat.type.accent(tokens);
    final isActive = stat.progress >= 0.8;

    return SizedBox(
      width: 136,
      child: DecoratedBox(
        decoration: isActive
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.card),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.22),
                    blurRadius: 10,
                    spreadRadius: 0,
                    offset: const Offset(0, 2),
                  ),
                ],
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
                    '${(stat.progress * 100).round()}%',
                    style: textTheme.labelMedium?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                stat.type.label(l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelLarge?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${stat.completedLabel} / ${stat.targetLabel}',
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
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
