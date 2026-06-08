part of '../../stats_screen.dart';

class StatsCalendarLegend extends StatelessWidget {
  const StatsCalendarLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        _LegendPill(
          label: l10n.statsEmpty,
          color: tokens.cardBackgroundSoft,
          borderColor: tokens.dividerColor,
        ),
        _LegendPill(
          label: l10n.statsLegendBad,
          color: tokens.dangerColor,
          alpha: 0.12,
        ),
        _LegendPill(
          label: l10n.statsLegendGood,
          color: tokens.warningColor,
          alpha: 0.18,
        ),
        _LegendPill(
          label: l10n.statsLegendBetter,
          color: tokens.infoColor,
          alpha: 0.18,
        ),
        _LegendPill(
          label: l10n.statsLegendBest,
          color: tokens.successColor,
          alpha: 0.22,
          borderColor: tokens.warningColor,
          glow: true,
        ),
      ],
    );
  }
}

class _LegendPill extends StatelessWidget {
  const _LegendPill({
    required this.label,
    required this.color,
    this.alpha = 0.12,
    this.borderColor,
    this.glow = false,
  });

  final String label;
  final Color color;
  final double alpha;
  final Color? borderColor;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveBorder = borderColor ?? color;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        border: Border.all(
          color: effectiveBorder.withValues(alpha: glow ? 0.8 : 0.28),
          width: glow ? 1.5 : 1.0,
        ),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: tokens.warningColor.withValues(alpha: 0.25),
                  blurRadius: 6,
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: color.withValues(alpha: glow ? 0.9 : 0.75),
                shape: BoxShape.circle,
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
        ),
      ),
    );
  }
}
