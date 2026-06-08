part of '../stats_screen.dart';

class StatsPeriodSwitcher extends StatelessWidget {
  const StatsPeriodSwitcher({
    required this.value,
    required this.onChanged,
    this.isPartnerView = false,
    super.key,
  });

  final StatsViewMode value;
  final ValueChanged<StatsViewMode> onChanged;
  final bool isPartnerView;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final options = isPartnerView
        ? const [StatsViewMode.today, StatsViewMode.week]
        : StatsViewMode.values;

    return PremiumSegmentedControl<StatsViewMode>(
      value: value,
      accent: tokens.reportsAccent,
      onChanged: onChanged,
      options: [
        for (final mode in options)
          PremiumSegmentedOption(
            value: mode,
            label: mode.label(l10n),
            icon: mode.icon,
          ),
      ],
    );
  }
}
