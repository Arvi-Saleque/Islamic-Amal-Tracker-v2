import 'dart:math' as math;

import 'package:flutter/material.dart' show TimeOfDay;

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/database/routine_time_key.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/utils/app_time_formatter.dart';
import '../../../../routine_times/domain/routine_time.dart';
import '../../../../day_planner/domain/plan_block_time.dart';
import '../../../../routine_times/routine_times_providers.dart';
import '../../../data/tracker_repository.dart';

/// Why a "+" made without picking a time adds nothing.
enum DhikrTapBlock {
  /// The time running now is full ("ক": no spill into another time).
  timeFull,

  /// None of the dhikr's times has started yet today.
  notStarted,

  /// Every time of the dhikr today is full.
  allDone,

  /// No time of the dhikr runs now or is still to come, and one that is
  /// over was not filled: it is not counted any more (the user's rule,
  /// 2026-12-07; "✓ করেছিলাম" marks it instead).
  timeOver,
}

/// One routine time of a dhikr today: its window in minutes after 00:00.
/// [lastNight]: the part after midnight of last night's time (Tahajjud at
/// 3 am, a late "Before sleep"), which the routine counts for yesterday.
class DhikrTapWindow {
  const DhikrTapWindow(
    this.time,
    this.start,
    this.end, {
    this.lastNight = false,
  });

  final RoutineTime time;
  final int start;
  final int end;
  final bool lastNight;

  RoutineTimeKey get key => time.key;
}

/// Where a "+" counts.
class DhikrTapTarget {
  const DhikrTapTarget.day()
    : slot = null,
      blocked = null,
      at = null,
      next = null,
      lastNight = false;

  const DhikrTapTarget.slot(RoutineTimeKey this.slot, {this.lastNight = false})
    : blocked = null,
      at = null,
      next = null;

  const DhikrTapTarget.blocked(DhikrTapBlock this.blocked, {this.at, this.next})
    : slot = null,
      lastNight = false;

  /// The routine time to count into; null with [blocked] null means the
  /// whole day (a dhikr in no routine time, as before).
  final RoutineTimeKey? slot;
  final DhikrTapBlock? blocked;

  /// The full time ([DhikrTapBlock.timeFull]).
  final DhikrTapWindow? at;

  /// The dhikr's next time today, if one is still to start.
  final DhikrTapWindow? next;

  /// [slot] is last night's time, counted on yesterday's log (as the
  /// routine does), not today's.
  final bool lastNight;

  bool get isDay => slot == null && blocked == null;
}

/// Where a "+" made without a time (the all-dhikr list, the big counter,
/// the Dhikir widget) counts for a dhikr in routine times (the user's rule,
/// 2026-11-24): the clock decides, not where the tap was.
///
/// * A time of the dhikr running now, while it has room.
/// * When the running time is full, nothing (no spill into another time).
/// * With none running, nothing: a time still to come is not counted early
///   and a time already over is not counted late (the user's rule,
///   2026-12-07, which replaced making up a missed time; a missed time is
///   marked with "✓ করেছিলাম" on its own card instead).
///
/// [roomIn] is what a time can still take (its own target minus its count);
/// [lastNightRoomIn] the same on yesterday's log, for a [DhikrTapWindow]
/// of last night (null: the repository caps it). Last night's time counts
/// only while it runs (after midnight, until it ends); it is never made up.
/// [windows] holds only times that have their own target; with none, the
/// day counts as before.
DhikrTapTarget resolveDhikrTapTarget({
  required List<DhikrTapWindow> windows,
  required int Function(RoutineTimeKey key) roomIn,
  int Function(RoutineTimeKey key)? lastNightRoomIn,
  required int nowMinute,
}) {
  if (windows.isEmpty) return const DhikrTapTarget.day();
  int room(DhikrTapWindow window) => window.lastNight
      ? (lastNightRoomIn?.call(window.key) ?? 1)
      : roomIn(window.key);
  final byStart = [...windows]..sort((a, b) => a.start.compareTo(b.start));
  DhikrTapWindow? next() => byStart
      .where((window) => !window.lastNight && window.start > nowMinute)
      .firstOrNull;

  final running = byStart
      .where((window) => window.start <= nowMinute && nowMinute < window.end)
      .toList();
  if (running.isNotEmpty) {
    for (final window in running) {
      if (room(window) > 0) {
        return DhikrTapTarget.slot(window.key, lastNight: window.lastNight);
      }
    }
    return DhikrTapTarget.blocked(
      DhikrTapBlock.timeFull,
      at: running.first,
      next: next(),
    );
  }

  final upcoming = next();
  if (upcoming != null) {
    return DhikrTapTarget.blocked(DhikrTapBlock.notStarted, next: upcoming);
  }
  final missed = byStart.any(
    (window) =>
        !window.lastNight && window.end <= nowMinute && room(window) > 0,
  );
  return DhikrTapTarget.blocked(
    missed ? DhikrTapBlock.timeOver : DhikrTapBlock.allDone,
  );
}

/// Today's windows of [item]'s routine times that have their own target,
/// from the routine's day [view] (one window per time). A block carried
/// over from the night before (Tahajjud after midnight) is last night's
/// time: a window with [DhikrTapWindow.lastNight], counted on yesterday's
/// log like the routine does (QA 2026-11-24: at 3 am a "+" said "after
/// Fajr has not started" while Tahajjud was running).
List<DhikrTapWindow> dhikrTapWindows(TrackerItem item, RoutineDayView view) {
  final keys = RoutineTimeKey.listFromValue(item.routineSlot);
  if (keys.isEmpty) return const [];
  final windows = <DhikrTapWindow>[];
  final seen = <(RoutineTimeKey, bool)>{};
  for (final block in view.plan.blocks) {
    final time = view.timesByRuleId[block.rule.id];
    if (time == null || !keys.contains(time.key)) continue;
    final id = (time.key, block.carriedOver);
    if (seen.contains(id)) continue;
    if (dhikrRoutineSlotTarget(item, time.key) <= 0) continue;
    seen.add(id);
    final span = block.carriedOver
        ? block.span
        : dhikrCountSpan(view, time, block.span);
    windows.add(
      DhikrTapWindow(time, span.start, span.end, lastNight: block.carriedOver),
    );
  }
  return windows;
}

/// [resolveDhikrTapTarget] for [item] on [date] at [now], by the clock (on
/// a past day every time is over, but last night's time that runs past
/// midnight while it still runs). Without
/// the routine's day view (or with none of the item's times in it) a dhikr
/// with its own per-time counts goes to its first time with room; only a
/// dhikr without them counts for the day.
DhikrTapTarget dhikrTapTargetFor({
  required TrackerItem item,
  required DhikrLog? log,
  required RoutineDayView? view,
  required DateTime date,
  required DateTime now,
  DhikrLog? yesterdayLog,
}) {
  final counts = DhikrLogCounts.of(log);
  int roomIn(RoutineTimeKey key) =>
      dhikrRoutineSlotTarget(item, key) -
      (counts.sessionCounts[key.value] ?? 0);
  final windows = view == null
      ? const <DhikrTapWindow>[]
      : dhikrTapWindows(item, view);
  if (windows.isEmpty) {
    // No clock windows (the routine's day view not ready, no prayer times
    // yet, e.g. right after a fresh install). A dhikr with its own count
    // per time must still count into a time, never into the day alone:
    // that made the day full (14/14) with only Fajr's 7 in a time, and the
    // Maghrib session then could add nothing (the owner's video,
    // 2026-12-07). Its first time with room, in its own order.
    final timed = [
      for (final key in RoutineTimeKey.listFromValue(item.routineSlot))
        if (dhikrRoutineSlotTarget(item, key) > 0) key,
    ];
    if (timed.isEmpty) return const DhikrTapTarget.day();
    for (final key in timed) {
      if (roomIn(key) > 0) return DhikrTapTarget.slot(key);
    }
    return const DhikrTapTarget.blocked(DhikrTapBlock.allDone);
  }
  final yesterday = DhikrLogCounts.of(yesterdayLog);
  // Minutes after [date]'s 00:00: past 1440 on an earlier day, so last
  // night's time that runs past midnight still counts there while it runs
  // and every other time of a past day is over.
  final nowMinute = dhikrMinutesIntoDay(date, now);
  return resolveDhikrTapTarget(
    windows: windows,
    roomIn: roomIn,
    lastNightRoomIn: (key) =>
        dhikrRoutineSlotTarget(item, key) -
        (yesterday.sessionCounts[key.value] ?? 0),
    nowMinute: nowMinute,
  );
}

/// What a "+" counted on last night's time says (the card shows today, so
/// the count is not seen there).
String dhikrTapLastNightMessage(AppLocalizations l10n, RoutineTime time) =>
    l10n.dhikrTapCountedLastNight(routineTimeName(l10n, time));

/// How long a counter waits after a save before it shows the saved count
/// in place of its own (a save that added less than shown).
const dhikrCountSettleDelay = Duration(milliseconds: 900);

/// Thrown by a "+" that adds nothing because of [DhikrTapBlock]; the
/// counters put their shown count back and show [message].
class DhikrCountNotAdded implements Exception {
  const DhikrCountNotAdded(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The message for a blocked "+".
String dhikrTapBlockedMessage(AppLocalizations l10n, DhikrTapTarget target) {
  String clock(int minute) => AppTimeFormatter.formatTimeOfDay(
    TimeOfDay(hour: (minute ~/ 60) % 24, minute: minute % 60),
    l10n.localeName,
  );
  final next = target.next;
  switch (target.blocked) {
    case DhikrTapBlock.timeFull:
      final full = routineTimeName(l10n, target.at!.time);
      return next == null
          ? l10n.dhikrTapTimeFull(full)
          : l10n.dhikrTapTimeFullNext(
              full,
              routineTimeName(l10n, next.time),
              clock(next.start),
            );
    case DhikrTapBlock.notStarted:
      return l10n.dhikrTapNotStarted(
        routineTimeName(l10n, next!.time),
        clock(next.start),
      );
    case DhikrTapBlock.timeOver:
      return l10n.dhikrTapTimeOver;
    case DhikrTapBlock.allDone:
    case null:
      return l10n.dhikrTapAllDone;
  }
}

/// Minutes from [day]'s 00:00 to [now]: past 1440 when [day] is earlier
/// than today, below 0 when it is later.
int dhikrMinutesIntoDay(DateTime day, DateTime now) {
  final from = DateTime.utc(day.year, day.month, day.day);
  final to = DateTime.utc(now.year, now.month, now.day);
  return to.difference(from).inDays * 1440 + now.hour * 60 + now.minute;
}

/// Whether a dhikr can be counted in one routine time now.
enum DhikrTimeGateState {
  /// It counts: its time runs now, or the time has no clock rule (a dhikr
  /// without its own count there, an "anytime" dhikr, no prayer times yet).
  open,

  /// Its time has not started ([DhikrTimeGate.start]).
  notYet,

  /// Its time is over; [DhikrTimeGate.canMarkDone] says whether it may
  /// still be marked done.
  over,
}

/// The user's rule (2026-12-07), the same on the Dhikr page, the routine
/// page and the routine's dhikr session: a dhikr with its own count in a
/// routine time is counted only while that time runs. Once the time is
/// over it is not counted, but "✓ করেছিলাম" may mark it done (the whole
/// count at once) until the midnight after the time ended, for whoever did
/// it without the phone at hand. Later days are closed.
class DhikrTimeGate {
  const DhikrTimeGate.open()
    : state = DhikrTimeGateState.open,
      start = null,
      canMarkDone = false;

  const DhikrTimeGate.notYet(int this.start)
    : state = DhikrTimeGateState.notYet,
      canMarkDone = false;

  const DhikrTimeGate.over({required this.canMarkDone})
    : state = DhikrTimeGateState.over,
      start = null;

  final DhikrTimeGateState state;

  /// Minutes after the day's 00:00 the time starts ([DhikrTimeGateState.notYet]).
  final int? start;
  final bool canMarkDone;

  bool get isOpen => state == DhikrTimeGateState.open;
}

/// The span of routine time [key] on [view]'s own day (not last night's
/// part carried past midnight), or null when the time is not on that day.
PlanBlockSpan? dhikrTimeSpan(RoutineDayView view, RoutineTimeKey key) {
  for (final block in view.plan.blocks) {
    if (block.carriedOver) continue;
    final time = view.timeOf(block);
    if (time?.key == key) return dhikrCountSpan(view, time!, block.span);
  }
  return null;
}

/// When a dhikr in routine time [time] can be counted on [view]'s day: it
/// opens when the time starts, as before (Friday's After Dhuhr after
/// Jumu'ah), but no longer closes while the waqt of the prayer it follows
/// still runs (the owner's screenshot, 2026-12-11: Friday 1:42 PM, Dhuhr
/// shown as now, Astaghfirullah said "সময় শেষ" because After Dhuhr ended at
/// 1:38). The five "after a prayer" times end at that waqt's end: Fajr at
/// sunrise, Dhuhr at Asr, Asr at Maghrib, Maghrib at Isha, Isha at midnight
/// (the day's log ends there). Other times (Duha, Tahajjud, before sleep,
/// the user's own) keep their window.
PlanBlockSpan dhikrCountSpan(
  RoutineDayView view,
  RoutineTime time,
  PlanBlockSpan span,
) {
  final prayers = view.prayers;
  if (prayers == null) return span;
  final waqtEnd = switch (time.builtin) {
    RoutineSlot.afterFajr => prayers.sunrise,
    RoutineSlot.afterDhuhr => prayers.asr,
    RoutineSlot.afterAsr => prayers.maghrib,
    RoutineSlot.afterMaghrib => prayers.isha,
    RoutineSlot.afterIsha => 1440,
    _ => null,
  };
  if (waqtEnd == null || waqtEnd <= span.start) return span;
  return PlanBlockSpan(span.start, math.max(span.end, waqtEnd));
}

/// [DhikrTimeGate] of [item] in routine time [key] for the log of [date]
/// at [now]. [view] is the routine's day view of [date]; without it (not
/// loaded, no prayer times) the time stays open, as a count must never be
/// lost to a missing clock.
DhikrTimeGate dhikrTimeGate({
  required TrackerItem item,
  required RoutineTimeKey? key,
  required RoutineDayView? view,
  required DateTime date,
  required DateTime now,
}) {
  if (key == null || view == null) return const DhikrTimeGate.open();
  if (dhikrRoutineSlotTarget(item, key) <= 0) return const DhikrTimeGate.open();
  final span = dhikrTimeSpan(view, key);
  if (span == null) return const DhikrTimeGate.open();
  final minute = dhikrMinutesIntoDay(date, now);
  if (minute < span.start) return DhikrTimeGate.notYet(span.start);
  if (minute < span.end) return const DhikrTimeGate.open();
  final midnightAfter = ((span.end - 1) ~/ 1440 + 1) * 1440;
  return DhikrTimeGate.over(canMarkDone: minute < midnightAfter);
}

/// Which of a dhikr's [times] (in page order) a counter counts into: the
/// one running now, else the next to start, else the first.
RoutineTime? dhikrCounterTime(
  List<RoutineTime?> times,
  DhikrTimeGate Function(RoutineTime? time) gateOf,
) {
  int rank(RoutineTime? time) => switch (gateOf(time).state) {
    DhikrTimeGateState.open => 0,
    DhikrTimeGateState.notYet => 1,
    DhikrTimeGateState.over => 2,
  };
  var best = times.first;
  for (final time in times.skip(1)) {
    if (rank(time) < rank(best)) best = time;
  }
  return best;
}

/// The routine times of [item] on [date] that are over, not full and may
/// still be marked done ("✓ করেছিলাম" on a card that is not under one time:
/// it marks all of them).
List<RoutineTimeKey> dhikrMarkableTimes({
  required TrackerItem item,
  required DhikrLog? log,
  required RoutineDayView? view,
  required DateTime date,
  required DateTime now,
}) {
  final counts = DhikrLogCounts.of(log);
  return [
    for (final key in RoutineTimeKey.listFromValue(item.routineSlot))
      if ((counts.sessionCounts[key.value] ?? 0) <
              dhikrRoutineSlotTarget(item, key) &&
          dhikrTimeGate(
            item: item,
            key: key,
            view: view,
            date: date,
            now: now,
          ).canMarkDone)
        key,
  ];
}

/// "{clock}" of a minute after a day's 00:00 (past midnight wraps).
String dhikrGateClock(AppLocalizations l10n, int minute) =>
    AppTimeFormatter.formatTimeOfDay(
      TimeOfDay(hour: (minute ~/ 60) % 24, minute: minute % 60),
      l10n.localeName,
    );

/// What a closed time says under its count: "৫:৪১ PM থেকে গোনা যাবে"
/// before it, "সময় শেষ · ৪/৭" after it (just "সময় শেষ" without a
/// [target]); null while it runs.
String? dhikrGateNote(
  AppLocalizations l10n,
  DhikrTimeGate gate, {
  int done = 0,
  int target = 0,
}) {
  String n(int value) =>
      AppTimeFormatter.localizeDigits('$value', l10n.localeName);
  return switch (gate.state) {
    DhikrTimeGateState.open => null,
    DhikrTimeGateState.notYet => l10n.dhikrGateFrom(
      dhikrGateClock(l10n, gate.start!),
    ),
    DhikrTimeGateState.over =>
      target > 0
          ? l10n.dhikrGateOver(n(done), n(target))
          : l10n.dhikrGateOverShort,
  };
}
