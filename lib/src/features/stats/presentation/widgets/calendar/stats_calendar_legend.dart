part of '../../stats_screen.dart';

class StatsCalendarLegend extends StatelessWidget {
  const StatsCalendarLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _LegendItem(label: 'Done', color: tokens.successColor),
        const SizedBox(width: AppSpacing.sm),
        _LegendItem(label: 'Partial', color: tokens.warningColor),
        const SizedBox(width: AppSpacing.sm),
        _LegendItem(label: 'Missed', color: tokens.dangerColor),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.label, required this.color});

  final String label;
  final Color color;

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
