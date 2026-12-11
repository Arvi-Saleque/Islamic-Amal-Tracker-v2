import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_enums.dart';
import '../../core/database/routine_time_key.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../day_planner/domain/day_plan.dart';
import '../day_planner/domain/plan_block_time.dart';
import '../day_planner/domain/plan_templates.dart';
import '../day_planner/presentation/providers/day_planner_providers.dart';
import '../routines/presentation/widgets/routine_helpers.dart';
import 'data/routine_times_repository.dart';
import 'domain/routine_time.dart';

/// Every routine time: built-in ones (with the user's changes) and the
/// user's own.
final routineTimesProvider = StreamProvider<List<RoutineTime>>((ref) {
  return ref.watch(routineTimesRepositoryProvider).watchTimes();
});

/// Active routine items by time key, each list in that time's order.
final routineItemsByTimeProvider =
    StreamProvider<Map<RoutineTimeKey, List<TrackerItem>>>((ref) {
      return ref.watch(routineTimesRepositoryProvider).watchItemsByTime();
    });

/// The times the routine page lists (`visibleRoutineTimes`).
final visibleRoutineTimesProvider = FutureProvider<List<RoutineTime>>((
  ref,
) async {
  final times = await ref.watch(routineTimesProvider.future);
  final items = await ref.watch(routineItemsByTimeProvider.future);
  return visibleRoutineTimes(times, {
    for (final entry in items.entries)
      if (entry.value.isNotEmpty) entry.key,
  });
});

/// One day of the routine page (and Home's "now" card): the prayers and the
/// listed routine times laid out on the day.
class RoutineDayView {
  const RoutineDayView({
    required this.plan,
    required this.timesByRuleId,
    required this.estimated,
    required this.timezone,
    this.prayers,
  });

  final DayPlan plan;

  /// The day's prayer times (minutes after 00:00), for the waqt a
  /// prayer-tied time counts in ([dhikrCountSpan]); null in old tests.
  final PrayerMinutes? prayers;

  /// The routine time of each timeline rule id (`RoutineTime.toPlanRules`).
  final Map<String, RoutineTime> timesByRuleId;

  /// No prayer location yet: the prayers are a fallback.
  final bool estimated;
  final String timezone;

  RoutineTime? timeOf(PlannedBlock block) => timesByRuleId[block.rule.id];
}

final routineDayViewProvider = FutureProvider.family<RoutineDayView, DateTime>((
  ref,
  day,
) async {
  final times = await ref.watch(visibleRoutineTimesProvider.future);
  final previous = DateTime(day.year, day.month, day.day - 1);
  final next = DateTime(day.year, day.month, day.day + 1);
  final yesterday = await ref.watch(plannerPrayerDayProvider(previous).future);
  final today = await ref.watch(plannerPrayerDayProvider(day).future);
  final tomorrow = await ref.watch(plannerPrayerDayProvider(next).future);

  final byId = <String, RoutineTime>{};
  final rules = <PlanBlockRule>[];
  for (final time in times) {
    for (final rule in time.toPlanRules()) {
      byId[rule.id] = time;
      rules.add(rule);
    }
  }
  return RoutineDayView(
    plan: buildDayPlan(
      day: day,
      rules: rules,
      yesterday: yesterday.minutes,
      today: today.minutes,
      tomorrow: tomorrow.minutes,
    ),
    timesByRuleId: byId,
    estimated: today.estimated,
    timezone: today.timezone,
    prayers: today.minutes,
  );
});

/// A timeline block's name: a built-in time's from the translations, the
/// user's own time's title.
String routineBlockTitle(AppLocalizations l10n, PlanBlockRule rule) {
  final slot = RoutineSlot.fromValue(rule.builtinKey);
  return slot == null
      ? planBlockTitleFor(rule.title, l10n.localeName)
      : routineSlotLabel(l10n, slot);
}

/// A routine time's name: a built-in time's from the translations, the
/// user's own time's title.
///
/// [jumuah]: a brother's Friday, when "After Dhuhr" is "After Jumu'ah"
/// (the owner, 2026-12-11: Jumu'ah everywhere on Friday).
String routineTimeName(
  AppLocalizations l10n,
  RoutineTime time, {
  bool jumuah = false,
}) {
  final slot = time.builtin;
  if (jumuah && slot == RoutineSlot.afterDhuhr) {
    return l10n.routineSlotAfterJumuah;
  }
  return slot == null
      ? planBlockTitleFor(time.title ?? '', l10n.localeName)
      : routineSlotLabel(l10n, slot);
}

/// The name of the time [key] stands for, or null for a key that matches
/// no time (a deleted own time, a time from a newer app version).
String? routineTimeKeyName(
  AppLocalizations l10n,
  RoutineTimeKey key,
  List<RoutineTime> times,
) {
  final slot = key.builtin;
  if (slot != null) return routineSlotLabel(l10n, slot);
  for (final time in times) {
    if (time.key == key) return routineTimeName(l10n, time);
  }
  return null;
}

/// One routine time to choose in a "when" picker.
class RoutineTimeOption {
  const RoutineTimeOption({
    required this.key,
    required this.label,
    required this.icon,
    this.own = false,
  });

  final RoutineTimeKey key;
  final String label;
  final IconData icon;

  /// A time the user (or a day template) made, not one of the nine
  /// worship times: pickers show these under "আরও সময়" (2026-11-20).
  final bool own;
}

/// Every routine time a "when" picker offers: the built-in ones in
/// day order, then the user's own (the one list every picker uses).
List<RoutineTimeOption> routineTimeOptions(
  AppLocalizations l10n,
  List<RoutineTime> times,
) => [
  for (final time in times)
    RoutineTimeOption(
      key: time.key,
      label: routineTimeName(l10n, time),
      icon: switch (time.builtin) {
        final RoutineSlot slot => routineSlotIcon(slot),
        null => Icons.event_note_rounded,
      },
      own: time.builtin == null,
    ),
];

/// The times a picker offers, built-in ones at their defaults until the
/// user's own times load.
final routineTimesForPickersProvider = Provider<List<RoutineTime>>((ref) {
  return ref.watch(routineTimesProvider).value ?? resolveRoutineTimes(const []);
});
