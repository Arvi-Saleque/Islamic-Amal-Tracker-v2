part of '../stats_screen.dart';

class StatsOwnerSwitcher extends StatelessWidget {
  const StatsOwnerSwitcher({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final StatsOwner value;
  final ValueChanged<StatsOwner> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    final l10n = AppLocalizations.of(context);

    return PremiumSegmentedControl<StatsOwner>(
      value: value,
      accent: tokens.reportsAccent,
      onChanged: onChanged,
      options: [
        PremiumSegmentedOption(
          value: StatsOwner.me,
          label: l10n.statsOwnerMyStats,
          icon: Icons.person_rounded,
        ),
        PremiumSegmentedOption(
          value: StatsOwner.partner,
          label: l10n.statsOwnerPartnerStats,
          icon: Icons.people_alt_rounded,
        ),
      ],
    );
  }
}
