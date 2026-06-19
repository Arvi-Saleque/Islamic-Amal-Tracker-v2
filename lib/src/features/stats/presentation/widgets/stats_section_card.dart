part of '../stats_screen.dart';

class StatsSectionStat {
  const StatsSectionStat({
    required this.type,
    required this.completedLabel,
    required this.targetLabel,
    required this.progress,
  });

  final StatsSectionType type;
  final String completedLabel;
  final String targetLabel;
  final double progress;
}

class StatsSectionCard extends StatelessWidget {
  const StatsSectionCard({required this.stat, super.key});

  final StatsSectionStat stat;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = stat.type.accent(tokens);

    return PremiumCard(
      accent: accent,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(
                icon: stat.type.icon,
                accent: accent,
                size: AppIconSizes.action,
                iconSize: AppIconSizes.md,
              ),
              const Spacer(),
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
          const SizedBox(height: AppSpacing.xs),
          Text(
            stat.type.label(l10n),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          PremiumProgressBar(progress: stat.progress, accent: accent),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TinyInfoBlock(
                  label: l10n.done,
                  value: AppTimeFormatter.localizeDigits(
                    stat.completedLabel,
                    l10n.localeName,
                  ),
                  accent: accent,
                ),
              ),
              if (stat.targetLabel != l10n.statsSeparate &&
                  stat.targetLabel.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: TinyInfoBlock(
                    label: l10n.statsTarget,
                    value: AppTimeFormatter.localizeDigits(
                      stat.targetLabel,
                      l10n.localeName,
                    ),
                    accent: tokens.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class TinyInfoBlock extends StatelessWidget {
  const TinyInfoBlock({
    required this.label,
    required this.value,
    required this.accent,
    super.key,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: accent.withValues(alpha: 0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MiniValuePill extends StatelessWidget {
  const MiniValuePill({
    required this.label,
    required this.icon,
    required this.accent,
    super.key,
  });

  final String label;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppIconSizes.xs, color: accent),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
