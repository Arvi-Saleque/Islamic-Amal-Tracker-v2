import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/chips/premium_selectable_pill.dart';
import '../../../routine_times/routine_times_providers.dart';
import 'time_entries.dart';

/// Under the sun path, when a prayer is picked: "সব" and one chip per
/// routine time of that prayer that has items ("তাহাজ্জুদ ১/১", "ফজরের পর
/// ৩/৩", "দুহা ০/১"), so each time can be shown on its own while the path
/// keeps its five prayers (the user's choice, 2026-11-20). Nothing when the
/// prayer has fewer than two such times.
class TimeSectionChips extends StatelessWidget {
  const TimeSectionChips({
    required this.sections,
    required this.selectedKey,
    required this.doneIn,
    required this.onPick,
    this.accent,
    super.key,
  });

  /// The picked prayer's sections, in day order.
  final List<TimeSectionItems> sections;

  /// The picked time (a [TimeSectionItems.key]); null = "সব".
  final String? selectedKey;

  /// How many items of a section are done there.
  final int Function(TimeSectionItems section) doneIn;
  final ValueChanged<String?> onPick;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    if (sections.length < 2) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final accent = this.accent ?? context.tokens.amal;
    String n(int value) =>
        AppTimeFormatter.localizeDigits('$value', l10n.localeName);
    final picked = sections.any((section) => section.key == selectedKey)
        ? selectedKey
        : null;
    Widget chip(String label, String? key) => Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
      child: PremiumSelectablePill(
        label: label,
        selected: picked == key,
        accent: accent,
        dense: true,
        filledWhenSelected: true,
        onTap: () => onPick(key),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            chip(l10n.all, null),
            for (final section in sections)
              chip(
                '${section.time == null ? l10n.amalSunAnytime : routineTimeName(l10n, section.time!)}'
                ' ${n(doneIn(section))}/${n(section.items.length)}',
                section.key,
              ),
          ],
        ),
      ),
    );
  }
}
