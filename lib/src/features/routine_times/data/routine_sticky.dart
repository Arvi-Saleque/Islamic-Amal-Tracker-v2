import 'dart:convert';

import '../../../core/database/routine_time_key.dart';
import '../../day_planner/domain/plan_block_time.dart';
import 'routine_nudges.dart';

/// How many days of running windows the phone gets at a time (redone
/// whenever the app runs).
const routineStickyDays = 2;

/// One routine time while it runs, for the notification that stays on the
/// phone (2026-12-04, the user: optional per time, off by default; a swipe
/// brings it back).
class RoutineStickyWindow {
  const RoutineStickyWindow({
    required this.id,
    required this.key,
    required this.title,
    required this.body,
    required this.start,
    required this.end,
  });

  /// `yyyy-MM-dd|<time key>`.
  final String id;

  /// The time key value (one notification per time on the phone).
  final String key;
  final String title;
  final String body;
  final DateTime start;
  final DateTime end;

  Map<String, Object> toJson() => {
    'id': id,
    'key': key,
    'title': title,
    'body': body,
    'start': start.millisecondsSinceEpoch,
    'end': end.millisecondsSinceEpoch,
  };
}

/// The texts of the running notification.
abstract interface class RoutineStickyTexts {
  /// "ফজরের পর চলছে".
  String title(String time);

  /// The items still to do.
  String left(List<String> items);

  /// An own time with nothing in it.
  String empty();
}

/// The windows of the times in [on], for [today] and the next days. A time
/// whose items are all done today (or an empty own time marked today) gets
/// nothing today; nothing that has already ended.
List<RoutineStickyWindow> planRoutineSticky(
  RoutineNudgeInput input, {
  required DateTime today,
  required Set<RoutineTimeKey> on,
  required RoutineStickyTexts texts,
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
      if (isToday && input.markedToday.contains(key)) continue;
      final all = input.itemTitles[key] ?? const <String>[];
      final left = isToday ? (input.pendingToday[key] ?? all) : all;
      if (all.isNotEmpty && left.isEmpty) continue;

      final (start, end) = time.windowOn(day);
      final span = resolvePlanBlockSpan(
        start: start,
        end: end,
        today: input.prayersOf(day),
        tomorrow: input.prayersOf(next),
      );
      if (span.durationMinutes <= 0) continue;
      final from = input.instantOf(day, span.start);
      final to = input.instantOf(day, span.end);
      if (!to.isAfter(input.now)) continue;
      final name = input.names[key] ?? '';
      windows.add(
        RoutineStickyWindow(
          id: '${_dayKey(day)}|${key.value}',
          key: key.value,
          title: texts.title(name),
          body: all.isEmpty ? texts.empty() : texts.left(left),
          start: from,
          end: to,
        ),
      );
    }
  }
  windows.sort((a, b) => a.start.compareTo(b.start));
  return windows;
}

String encodeRoutineStickyWindows(List<RoutineStickyWindow> windows) =>
    jsonEncode([for (final window in windows) window.toJson()]);

String _dayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
