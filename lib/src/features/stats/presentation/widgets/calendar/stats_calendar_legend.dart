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
          color: tokens.cardBackgroundSoft.withValues(alpha: 0.3),
          borderColor: tokens.dividerColor.withValues(alpha: 0.2),
          dotColor: tokens.textMuted.withValues(alpha: 0.4),
        ),
        _LegendPill(
          label: l10n.statsLegendBad,
          color: tokens.reportsAccent.withValues(alpha: 0.08),
          borderColor: tokens.reportsAccent.withValues(alpha: 0.15),
          dotColor: tokens.reportsAccent.withValues(alpha: 0.25),
        ),
        _LegendPill(
          label: l10n.statsLegendGood,
          color: tokens.reportsAccent.withValues(alpha: 0.22),
          borderColor: tokens.reportsAccent.withValues(alpha: 0.35),
          dotColor: tokens.reportsAccent.withValues(alpha: 0.48),
        ),
        _LegendPill(
          label: l10n.statsLegendBetter,
          color: tokens.reportsAccent.withValues(alpha: 0.48),
          borderColor: tokens.reportsAccent.withValues(alpha: 0.65),
          dotColor: tokens.reportsAccent.withValues(alpha: 0.72),
        ),
        _LegendPill(
          label: l10n.statsLegendBest,
          color: tokens.reportsAccent.withValues(alpha: 0.8),
          borderColor: tokens.warningColor,
          dotColor: tokens.reportsAccent,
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
    required this.borderColor,
    required this.dotColor,
    this.glow = false,
  });

  final String label;
  final Color color;
  final Color borderColor;
  final Color dotColor;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        border: Border.all(
          color: borderColor,
          width: glow ? 1.5 : 1.0,
        ),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: tokens.warningColor.withValues(alpha: 0.3),
                  blurRadius: 12,
                  spreadRadius: 1,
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
                color: dotColor,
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
