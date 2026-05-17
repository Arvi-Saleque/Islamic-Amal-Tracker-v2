part of '../stats_screen.dart';

class StatsPeriodSwitcher extends StatelessWidget {
  const StatsPeriodSwitcher({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final StatsViewMode value;
  final ValueChanged<StatsViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return PremiumSegmentedControl<StatsViewMode>(
      value: value,
      accent: tokens.reportsAccent,
      onChanged: onChanged,
      options: [
        for (final mode in StatsViewMode.values)
          PremiumSegmentedOption(
            value: mode,
            label: mode.label(l10n),
            icon: mode.icon,
          ),
      ],
    );
  }
}
