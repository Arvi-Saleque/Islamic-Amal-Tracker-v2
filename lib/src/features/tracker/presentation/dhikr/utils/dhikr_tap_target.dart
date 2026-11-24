import 'package:flutter/material.dart' show TimeOfDay;

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/routine_time_key.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/utils/app_time_formatter.dart';
import '../../../../routine_times/domain/routine_time.dart';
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
}

/// One routine time of a dhikr today: its window in minutes after 00:00.
class DhikrTapWindow {
  const DhikrTapWindow(this.time, this.start, this.end);

  final RoutineTime time;
  final int start;
  final int end;

  RoutineTimeKey get key => time.key;
}

/// Where a "+" counts.
class DhikrTapTarget {
  const DhikrTapTarget.day()
    : slot = null,
      blocked = null,
      at = null,
      next = null;

  const DhikrTapTarget.slot(RoutineTimeKey this.slot)
    : blocked = null,
      at = null,
      next = null;

  const DhikrTapTarget.blocked(DhikrTapBlock this.blocked, {this.at, this.next})
    : slot = null;

  /// The routine time to count into; null with [blocked] null means the
  /// whole day (a dhikr in no routine time, as before).
  final RoutineTimeKey? slot;
  final DhikrTapBlock? blocked;

  /// The full time ([DhikrTapBlock.timeFull]).
  final DhikrTapWindow? at;

  /// The dhikr's next time today, if one is still to start.
  final DhikrTapWindow? next;

  bool get isDay => slot == null && blocked == null;
}

/// Where a "+" made without a time (the all-dhikr list, the big counter,
/// the Dhikir widget) counts for a dhikr in routine times (the user's rule,
/// 2026-11-24): the clock decides, not where the tap was.
///
/// * A time of the dhikr running now, while it has room.
/// * When the running time is full, nothing (no spill into another time).
/// * With none running, the latest time already over that still has room
///   (making up a missed one), never a time still to come.
///
/// [roomIn] is what a time can still take (its own target minus its count).
/// [windows] holds only times that have their own target; with none, the
/// day counts as before.
DhikrTapTarget resolveDhikrTapTarget({
  required List<DhikrTapWindow> windows,
  required int Function(RoutineTimeKey key) roomIn,
  required int nowMinute,
}) {
  if (windows.isEmpty) return const DhikrTapTarget.day();
  final byStart = [...windows]..sort((a, b) => a.start.compareTo(b.start));
  DhikrTapWindow? next() =>
      byStart.where((window) => window.start > nowMinute).firstOrNull;

  final running = byStart
      .where((window) => window.start <= nowMinute && nowMinute < window.end)
      .toList();
  if (running.isNotEmpty) {
    for (final window in running) {
      if (roomIn(window.key) > 0) return DhikrTapTarget.slot(window.key);
    }
    return DhikrTapTarget.blocked(
      DhikrTapBlock.timeFull,
      at: running.first,
      next: next(),
    );
  }

  final over = byStart.where((window) => window.end <= nowMinute).toList()
    ..sort((a, b) => b.end.compareTo(a.end));
  for (final window in over) {
    if (roomIn(window.key) > 0) return DhikrTapTarget.slot(window.key);
  }
  final upcoming = next();
  if (upcoming != null) {
    return DhikrTapTarget.blocked(DhikrTapBlock.notStarted, next: upcoming);
  }
  return const DhikrTapTarget.blocked(DhikrTapBlock.allDone);
}

/// Today's windows of [item]'s routine times that have their own target,
/// from the routine's day [view] (one window per time; a block carried
/// over from the night before belongs to yesterday).
List<DhikrTapWindow> dhikrTapWindows(TrackerItem item, RoutineDayView view) {
  final keys = RoutineTimeKey.listFromValue(item.routineSlot);
  if (keys.isEmpty) return const [];
  final windows = <DhikrTapWindow>[];
  final seen = <RoutineTimeKey>{};
  for (final block in view.plan.blocks) {
    if (block.carriedOver) continue;
    final time = view.timesByRuleId[block.rule.id];
    if (time == null || !keys.contains(time.key) || seen.contains(time.key)) {
      continue;
    }
    if (dhikrRoutineSlotTarget(item, time.key) <= 0) continue;
    seen.add(time.key);
    windows.add(DhikrTapWindow(time, block.span.start, block.span.end));
  }
  return windows;
}

/// [resolveDhikrTapTarget] for [item] on [date] at [now]: a past day counts
/// as over (every time can be made up), today goes by the clock. Without
/// the routine's day view the day counts, as before.
DhikrTapTarget dhikrTapTargetFor({
  required TrackerItem item,
  required DhikrLog? log,
  required RoutineDayView? view,
  required DateTime date,
  required DateTime now,
}) {
  if (view == null) return const DhikrTapTarget.day();
  final counts = DhikrLogCounts.of(log);
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  final nowMinute = day.isBefore(today) ? 24 * 60 : now.hour * 60 + now.minute;
  return resolveDhikrTapTarget(
    windows: dhikrTapWindows(item, view),
    roomIn: (key) =>
        dhikrRoutineSlotTarget(item, key) -
        (counts.sessionCounts[key.value] ?? 0),
    nowMinute: nowMinute,
  );
}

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
    case DhikrTapBlock.allDone:
    case null:
      return l10n.dhikrTapAllDone;
  }
}
