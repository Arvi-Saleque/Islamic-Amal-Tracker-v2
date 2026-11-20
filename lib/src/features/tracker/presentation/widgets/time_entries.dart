import 'dart:convert';

import '../../../../core/database/app_database.dart';
import '../../../day_planner/domain/plan_block_time.dart';
import '../../../routine_times/domain/routine_time.dart';
import '../../../routines/presentation/widgets/routine_helpers.dart';
import '../daily_amal/models/amal_time_group.dart';
import '../daily_amal/providers/amal_view_controller.dart';
import '../dhikr/widgets/dhikr_helpers.dart';
import '../reading/widgets/reading_helpers.dart';

// The by-time views of the Amal, Dhikr and Reading pages. An item in
// several routine times is listed under each of them, like on the routine
// page (amal too since 2026-11-20: one amal, one tick, shown in every time
// it is in); with a target of its own in a time, that time's count is what
// counts there.

/// One routine time (null = "any time") and the items listed under it.
class TimeSectionItems {
  const TimeSectionItems(this.time, this.items);

  final RoutineTime? time;
  final List<TrackerItem> items;

  /// The sun path group this section belongs to.
  AmalTimeGroup groupOn(PrayerMinutes prayers) =>
      time?.groupOn(prayers) ?? AmalTimeGroup.anytime;

  /// The section's key for the open/closed toggles.
  String get key => time?.key.value ?? 'anytime';
}

/// [items] under each of their times, sections in day order, "any time"
/// last; empty sections are left out.
List<TimeSectionItems> itemsByEveryTime(
  List<TrackerItem> items,
  List<RoutineTime> times,
  PrayerMinutes prayers,
) {
  final byTime = <RoutineTime?, List<TrackerItem>>{};
  for (final item in items) {
    final itemTimes = routineTimesOf(item.routineSlot, times);
    if (itemTimes.isEmpty) {
      byTime.putIfAbsent(null, () => []).add(item);
    } else {
      for (final time in itemTimes) {
        byTime.putIfAbsent(time, () => []).add(item);
      }
    }
  }
  return [
    for (final time in [...routineTimesInDayOrder(times, prayers), null])
      if (byTime[time]?.isNotEmpty ?? false)
        TimeSectionItems(time, byTime[time]!),
  ];
}

/// The sections a by-time view shows for [choice]: only the picked
/// prayer's times, or only the picked time of them (the user's request,
/// 2026-11-20: like the routine page, other times are not shown at all).
/// A picked time that has no items any more shows the whole prayer.
List<TimeSectionItems> sectionsForChoice(
  List<TimeSectionItems> sections,
  AmalViewChoice choice,
  PrayerMinutes prayers,
) {
  if (choice.isAll) return sections;
  final inGroup = [
    for (final section in sections)
      if (section.groupOn(prayers) == choice.group) section,
  ];
  final key = choice.timeKey;
  if (key == null) return inGroup;
  final picked = [
    for (final section in inGroup)
      if (section.key == key) section,
  ];
  return picked.isEmpty ? inGroup : picked;
}

/// The times of the picked prayer, for the chips under the sun path.
List<TimeSectionItems> sectionsOfGroup(
  List<TimeSectionItems> sections,
  AmalTimeGroup? group,
  PrayerMinutes prayers,
) => group == null
    ? const []
    : [
        for (final section in sections)
          if (section.groupOn(prayers) == group) section,
      ];

/// Done/total and average progress per sun path group; every group is in
/// the map (empty ones as 0/0).
Map<AmalTimeGroup, AmalGroupProgress> timeGroupProgress(
  List<TimeSectionItems> sections,
  PrayerMinutes prayers,
  double Function(TrackerItem item, RoutineTime? time) progressOf,
) {
  final sums = <AmalTimeGroup, (int done, int total, double sum)>{};
  for (final section in sections) {
    final group = section.groupOn(prayers);
    var (done, total, sum) = sums[group] ?? (0, 0, 0.0);
    for (final item in section.items) {
      final progress = progressOf(item, section.time).clamp(0.0, 1.0);
      total++;
      sum += progress;
      if (progress >= 1) done++;
    }
    sums[group] = (done, total, sum);
  }
  return {
    for (final group in AmalTimeGroup.values)
      group: () {
        final (done, total, sum) = sums[group] ?? (0, 0, 0.0);
        return AmalGroupProgress(
          done,
          total,
          fraction: total == 0 ? 0 : sum / total,
        );
      }(),
  };
}

/// The target an item has of its own in [time] (`slot_targets`, else its
/// per-session target), or null when [time] counts the whole day.
double? ownTimeTarget(TrackerItem item, RoutineTime? time) {
  if (time == null) return null;
  final target = getSessionTargetForSlot(item, time.key);
  return target != null && target > 0 ? target : null;
}

/// What a log holds for one routine time (`session_counts_json` /
/// `session_values_json`).
double sessionAmount(String? sessionJson, RoutineTime time) {
  if (sessionJson == null || sessionJson.isEmpty) return 0;
  try {
    final decoded = jsonDecode(sessionJson);
    if (decoded is Map) {
      final value = decoded[time.key.value];
      if (value is num) return value.toDouble();
    }
  } catch (_) {}
  return 0;
}

/// A dhikr's progress under [time]: that time's count against its own
/// target, else the day's count against the day's target.
double dhikrTimeProgress(TrackerItem item, DhikrLog? log, RoutineTime? time) {
  final own = ownTimeTarget(item, time);
  if (own != null) {
    return (sessionAmount(log?.sessionCountsJson, time!) / own).clamp(0.0, 1.0);
  }
  final target = dhikrTargetFor(item, log);
  final completed = log?.completedCount ?? 0;
  if (target > 0) return (completed / target).clamp(0.0, 1.0);
  return completed > 0 ? 1 : 0;
}

/// What the Dhikr page's big counter shows when it counts into routine
/// time [time] (the by-time view, 2026-11-18): that time's count against its
/// own target when the time has one, as the routine's dhikr session does;
/// else the day's count against the day's target. [own] says which.
({int current, int target, bool own}) dhikrCounterIn(
  TrackerItem item,
  DhikrLog? log,
  RoutineTime? time,
) {
  final own = ownTimeTarget(item, time);
  if (own != null) {
    return (
      current: sessionAmount(log?.sessionCountsJson, time!).round(),
      target: own.round(),
      own: true,
    );
  }
  return (
    current: log?.completedCount ?? 0,
    target: dhikrTargetFor(item, log),
    own: false,
  );
}

/// A reading's progress under [time], like [dhikrTimeProgress].
double readingTimeProgress(
  TrackerItem item,
  ReadingLog? log,
  RoutineTime? time,
) {
  final own = ownTimeTarget(item, time);
  if (own != null) {
    return (sessionAmount(log?.sessionValuesJson, time!) / own).clamp(0.0, 1.0);
  }
  return readingProgressFor(item, log);
}
