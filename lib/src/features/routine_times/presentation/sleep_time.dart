import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../day_planner/domain/plan_block_time.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import '../../routines/presentation/widgets/routine_helpers.dart';
import '../../settings/data/settings_repository.dart';
import '../data/routine_times_repository.dart';
import '../domain/routine_time.dart';
import '../routine_times_providers.dart';

// "When do you sleep?" (routine times plan, 2026-11-19): asked once in
// onboarding and on the routine page; "Before sleep" becomes the
// [beforeSleepMinutes] before the answer.

/// Synced: the routine page asked (answered or put away).
const sleepTimeAskedSettingKey = 'routine.sleep_time_asked';

/// The bedtimes offered (minute of the day), 10 pm to midnight.
const sleepTimeChoices = [22 * 60, 22 * 60 + 30, 23 * 60, 23 * 60 + 30, 0];

/// "Before sleep" at the code's default (10 pm, no own sleep time).
bool beforeSleepAtDefault(List<RoutineTime> times) {
  final base = builtinRoutineTimeDefaults[RoutineSlot.beforeSleep]!;
  for (final time in times) {
    if (time.builtin != RoutineSlot.beforeSleep) continue;
    return time.start == base.start && time.end == base.end;
  }
  return false;
}

/// The bedtime "Before sleep" was set from (its end, when it is a clock
/// time the user set), or null.
int? chosenSleepMinute(List<RoutineTime> times) {
  for (final time in times) {
    if (time.builtin != RoutineSlot.beforeSleep) continue;
    if (!time.pinned || time.end.anchor != PlanAnchor.fixed) return null;
    return time.end.minutes;
  }
  return null;
}

/// Sets "Before sleep" to the [beforeSleepMinutes] before [minute] and
/// marks the question asked.
Future<void> saveSleepTime(
  WidgetRef ref,
  AppLocalizations l10n,
  int minute,
) async {
  await ref
      .read(routineTimesRepositoryProvider)
      .pinBuiltin(
        RoutineSlot.beforeSleep,
        title: routineSlotLabel(l10n, RoutineSlot.beforeSleep),
        start: PlanTimePoint(
          anchor: PlanAnchor.fixed,
          minutes: (minute - beforeSleepMinutes) % 1440,
        ),
        end: PlanTimePoint(anchor: PlanAnchor.fixed, minutes: minute % 1440),
      );
  await markSleepTimeAsked(ref);
}

Future<void> markSleepTimeAsked(WidgetRef ref) => ref
    .read(settingsRepositoryProvider)
    .setSettingValue(sleepTimeAskedSettingKey, 'true');

final sleepTimeAskedProvider = StreamProvider<bool>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(sleepTimeAskedSettingKey)
      .map((value) => value == 'true');
});

/// The bedtime choices: 10 pm to midnight, and "another time".
class SleepTimeChips extends ConsumerWidget {
  const SleepTimeChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final times = ref.watch(routineTimesProvider).value ?? const [];
    final chosen = chosenSleepMinute(times);
    final otherMinute = chosen != null && !sleepTimeChoices.contains(chosen)
        ? chosen
        : null;

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final minute in sleepTimeChoices)
          PremiumSelectablePill(
            key: ValueKey('sleep-time-$minute'),
            label: plannerClock(minute, l10n.localeName),
            accent: tokens.primaryAccent,
            dense: true,
            selected: chosen == minute,
            onTap: () => saveSleepTime(ref, l10n, minute),
          ),
        PremiumSelectablePill(
          key: const ValueKey('sleep-time-other'),
          label: otherMinute != null
              ? plannerClock(otherMinute, l10n.localeName)
              : l10n.sleepTimeOther,
          icon: Icons.schedule_rounded,
          accent: tokens.primaryAccent,
          dense: true,
          selected: otherMinute != null,
          onTap: () async {
            final start = chosen ?? 23 * 60;
            final picked = await AppTimePicker.show(
              context: context,
              initialTime: TimeOfDay(hour: start ~/ 60, minute: start % 60),
              title: l10n.sleepTimeQuestion,
            );
            if (picked == null) return;
            await saveSleepTime(ref, l10n, picked.hour * 60 + picked.minute);
          },
        ),
      ],
    );
  }
}

/// The routine page's "When do you sleep?" card, until answered or put
/// away, while "Before sleep" is still at 10 pm.
class SleepTimeCard extends ConsumerWidget {
  const SleepTimeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final times = ref.watch(routineTimesProvider).value;
    final asked = ref.watch(sleepTimeAskedProvider).value;
    if (times == null || asked != false || !beforeSleepAtDefault(times)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: PremiumCard(
        accent: tokens.primaryAccent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bedtime_rounded, color: tokens.primaryAccent),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.sleepTimeQuestion,
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.sleepTimeBody,
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            const SleepTimeChips(),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const ValueKey('sleep-time-later'),
                onPressed: () => markSleepTimeAsked(ref),
                child: Text(l10n.routineNudgeNotNow),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
