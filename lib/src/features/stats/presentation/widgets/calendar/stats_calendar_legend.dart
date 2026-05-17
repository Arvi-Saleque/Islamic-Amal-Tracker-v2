part of '../../stats_screen.dart';

class StatsCalendarLegend extends StatelessWidget {
  const StatsCalendarLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      children: [
        _LegendItem(label: l10n.statsEmpty, color: tokens.cardBackgroundSoft),
        _LegendItem(label: l10n.statsLogged, color: tokens.dividerColor),
        _LegendItem(label: l10n.statsPartial, color: tokens.warningColor),
        _LegendItem(label: l10n.statsCompleted, color: tokens.successColor),
        _LegendItem(
          label: l10n.statsPerfectDay,
          color: tokens.successColor,
          isPerfect: true,
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.color,
    this.isPerfect = false,
  });

  final String label;
  final Color color;
  final bool isPerfect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(AppRadius.badge),
            border: isPerfect
                ? Border.all(color: tokens.warningColor, width: 1.5)
                : null,
            boxShadow: isPerfect
                ? [
                    BoxShadow(
                      color: tokens.warningColor.withValues(alpha: 0.4),
                      blurRadius: 4,
                    ),
                  ]
                : null,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
