import 'dart:convert';

import '../../../core/database/routine_time_key.dart';
import '../../day_planner/domain/plan_block_time.dart';
import 'routine_nudges.dart';

/// How many days of running windows the phone gets at a time (redone
/// whenever the app runs).
const routineStickyDays = 2;

/// One routine time while it runs, for the notification that stays on the
/// phone (2026-12-04, the user: optional per time, off by default; a swipe
/// brings it back). Today's windows stay after they end: the phone shows the
/// ones not done as missed (routine support, 2026-12-05).
class RoutineStickyWindow {
  const RoutineStickyWindow({
    required this.id,
    required this.key,
    required this.name,
    required this.title,
    required this.body,
    required this.start,
    required this.end,
    this.done,
  });

  /// `yyyy-MM-dd|<time key>`.
  final String id;

  /// The time key value (one notification per time on the phone).
  final String key;

  /// The time's name ("ব্যায়াম").
  final String name;
  final String title;
  final String body;
  final DateTime start;
  final DateTime end;

  /// What "Done ✓" on the notification queues for the app (see
  /// [RoutineDoneEvent]); null = no button (an item that needs the app,
  /// like reading).
  final List<RoutineDoneEvent>? done;

  String get day => id.split('|').first;

  Duration get duration => end.difference(start);

  Map<String, Object> toJson() => {
    'id': id,
    'key': key,
    'name': name,
    'title': title,
    'body': body,
    'start': start.millisecondsSinceEpoch,
    'end': end.millisecondsSinceEpoch,
    if (done case final done?) 'done': [for (final e in done) e.toJson()],
  };
}

/// One widget-queue event the phone writes when "Done ✓" is tapped (applied
/// by `WidgetActionSyncService` on the next start, like a widget tap).
class RoutineDoneEvent {
  const RoutineDoneEvent.amal(this.id)
    : queue = 'amal',
      type = 'mark_daily_amal_done',
      amount = 1,
      slot = null;

  const RoutineDoneEvent.dhikr(this.id, this.amount, String this.slot)
    : queue = 'dhikr',
      type = 'increment_dhikir_count';

  /// An own time with nothing in it: its day status becomes done.
  const RoutineDoneEvent.ownTime(this.id)
    : queue = 'amal',
      type = routineTimeDoneEventType,
      amount = 1,
      slot = null;

  /// `amal` or `dhikr`: which widget queue.
  final String queue;
  final String type;

  /// Tracker item id, or the own time's block id.
  final String id;
  final int amount;
  final String? slot;

  Map<String, Object> toJson() => {
    'q': queue,
    'type': type,
    'id': id,
    'amount': amount,
    'slot': ?slot,
  };
}

/// Widget-queue event types the routine notifications write (the time key
/// value goes in `routineSlot`).
const routineTimeDoneEventType = 'mark_routine_time_done';
const routineTimeSkipEventType = 'skip_routine_time';

/// The texts of the running notification.
abstract interface class RoutineStickyTexts {
  /// "এখন: ব্যায়াম (৬:৩০–৭:০০)".
  String title(String time, DateTime start, DateTime end);

  /// The items still to do.
  String left(List<String> items);

  /// An own time with nothing in it.
  String empty();
}

/// The windows of the times in [on], for [today] and the next days. A time
/// whose items are all done today, an empty own time marked today, or a time
/// skipped today gets nothing today. [moves] puts a time somewhere else
/// today (re-planned after it was missed). Today's windows stay after they
/// end (missed); later days' only while ahead.
List<RoutineStickyWindow> planRoutineSticky(
  RoutineNudgeInput input, {
  required DateTime today,
  required Set<RoutineTimeKey> on,
  required RoutineStickyTexts texts,
  Map<RoutineTimeKey, (DateTime, DateTime)> moves = const {},
  List<RoutineDoneEvent>? Function(RoutineTimeKey key, bool today)? done,
  int days = routineStickyDays,
}) {
  final windows = <RoutineStickyWindow>[];
  if (on.isEmpty) return windows;
  for (var offset = 0; offset < days; offset++) {
    final day = DateTime(today.year, today.month, today.day + offset);
    final next = DateTime(day.year, day.month, day.day + 1);
    final isToday = offset == 0;
    for (final time in input.times) {
      final key = time.key;
      if (!on.contains(key)) continue;
      if (!time.repeat.occursOn(day)) continue;
      if (isToday &&
          (input.markedToday.contains(key) ||
              input.skippedToday.contains(key))) {
        continue;
      }
      final all = input.itemTitles[key] ?? const <String>[];
      final left = isToday ? (input.pendingToday[key] ?? all) : all;
      if (all.isNotEmpty && left.isEmpty) continue;

      DateTime from, to;
      final moved = isToday ? moves[key] : null;
      if (moved != null) {
        (from, to) = moved;
      } else {
        final (start, end) = time.windowOn(day);
        final span = resolvePlanBlockSpan(
          start: start,
          end: end,
          today: input.prayersOf(day),
          tomorrow: input.prayersOf(next),
        );
        if (span.durationMinutes <= 0) continue;
        from = input.instantOf(day, span.start);
        to = input.instantOf(day, span.end);
      }
      if (!to.isAfter(from)) continue;
      if (!isToday && !to.isAfter(input.now)) continue;
      final name = input.names[key] ?? '';
      windows.add(
        RoutineStickyWindow(
          id: '${routineDayKey(day)}|${key.value}',
          key: key.value,
          name: name,
          title: texts.title(name, from, to),
          body: all.isEmpty ? texts.empty() : texts.left(left),
          start: from,
          end: to,
          done: done?.call(key, isToday),
        ),
      );
    }
  }
  windows.sort((a, b) => a.start.compareTo(b.start));
  return windows;
}

/// Today's windows that ended without being done.
List<RoutineStickyWindow> missedRoutineWindows(
  List<RoutineStickyWindow> windows, {
  required DateTime today,
  required DateTime now,
}) => [
  for (final w in windows)
    if (w.day == routineDayKey(today) && !w.end.isAfter(now)) w,
];

/// (a) Start now, one after another, each with its own length.
Map<String, (DateTime, DateTime)> planBackToBack(
  List<RoutineStickyWindow> missed,
  DateTime now,
) {
  final moves = <String, (DateTime, DateTime)>{};
  var at = now;
  for (final w in missed) {
    moves[w.key] = (at, at.add(w.duration));
    at = at.add(w.duration);
  }
  return moves;
}

/// (b) Later today in the free gaps between the times still ahead
/// ([busy]), first fit in order, from the next 5-minute mark; a task that
/// fits nowhere before [dayEnd] is left out (the user decides on it).
Map<String, (DateTime, DateTime)> planFreeSlots(
  List<RoutineStickyWindow> missed, {
  required List<(DateTime, DateTime)> busy,
  required DateTime now,
  required DateTime dayEnd,
}) {
  final taken = [...busy]..sort((a, b) => a.$1.compareTo(b.$1));
  final minute = DateTime(now.year, now.month, now.day, now.hour, now.minute);
  final start = minute.add(Duration(minutes: (5 - minute.minute % 5) % 5));
  final moves = <String, (DateTime, DateTime)>{};
  for (final w in missed) {
    var at = start;
    for (final (from, to) in taken) {
      if (!at.add(w.duration).isAfter(from)) break;
      if (to.isAfter(at)) at = to;
    }
    final end = at.add(w.duration);
    if (end.isAfter(dayEnd)) continue;
    moves[w.key] = (at, end);
    taken
      ..add((at, end))
      ..sort((a, b) => a.$1.compareTo(b.$1));
  }
  return moves;
}

String encodeRoutineStickyWindows(List<RoutineStickyWindow> windows) =>
    jsonEncode([for (final window in windows) window.toJson()]);

String routineDayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
