import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/routine_time_key.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../../../../routine_times/presentation/more_routine_times.dart';
import '../../../../../routine_times/routine_times_providers.dart';

/// "রুটিনে যোগ করুন": any time, or one or more routine times (built-in or
/// the user's own), like the dhikr and reading sheets. Keys no chip shows
/// (a time from a newer app version) are kept.
class DailyAmalRoutineSelector extends ConsumerWidget {
  const DailyAmalRoutineSelector({
    required this.keys,
    required this.onChanged,
    super.key,
  });

  final List<RoutineTimeKey> keys;
  final ValueChanged<List<RoutineTimeKey>> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.amal;
    final options = routineTimeOptions(
      l10n,
      ref.watch(routineTimesForPickersProvider),
    );
    final shown = {for (final option in options) option.key};
    Widget pill(RoutineTimeOption option) => PremiumSelectablePill(
      label: option.label,
      selected: keys.contains(option.key),
      accent: accent,
      filledWhenSelected: true,
      onTap: () => onChanged(
        keys.contains(option.key)
            ? [
                for (final key in keys)
                  if (key != option.key) key,
              ]
            : [...keys, option.key],
      ),
    );
    final own = [
      for (final option in options)
        if (option.own) option,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.schedule_outlined,
              size: 18,
              color: tokens.textSecondary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              l10n.assignToRoutine,
              style: textTheme.labelLarge?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PremiumSelectablePill(
              label: l10n.amalSunAnytime,
              selected: !keys.any(shown.contains),
              accent: accent,
              filledWhenSelected: true,
              onTap: () => onChanged([
                for (final key in keys)
                  if (!shown.contains(key)) key,
              ]),
            ),
            for (final option in options)
              if (!option.own) pill(option),
          ],
        ),
        MoreRoutineTimes(
          count: own.length,
          anyPicked: own.any((option) => keys.contains(option.key)),
          accent: accent,
          builder: (context) => Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [for (final option in own) pill(option)],
          ),
        ),
      ],
    );
  }
}
