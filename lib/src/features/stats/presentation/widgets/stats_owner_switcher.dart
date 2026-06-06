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

    return PremiumSegmentedControl<StatsOwner>(
      value: value,
      accent: tokens.reportsAccent,
      onChanged: onChanged,
      options: const [
        PremiumSegmentedOption(
          value: StatsOwner.me,
          label: 'My Stats',
          icon: Icons.person_rounded,
        ),
        PremiumSegmentedOption(
          value: StatsOwner.partner,
          label: 'Partner Stats',
          icon: Icons.people_alt_rounded,
        ),
      ],
    );
  }
}
