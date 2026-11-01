import '../../../core/database/routine_time_key.dart';
import '../../day_planner/domain/plan_block_time.dart';
import '../../reminders/data/routine_nudge_notifications.dart';
import '../domain/routine_time.dart';

/// How many minutes before a time starts (and before it ends) a nudge comes.
const routineNudgeLeadMinutes = 10;

/// How many days ahead nudges are scheduled (redone whenever the app runs).
const routineNudgeDays = 3;

/// The texts of a nudge, from the translations.
abstract interface class RoutineNudgeTexts {
  String startTitle(String time, int minutes);
  String endTitle(String time, int minutes);

  /// The items still to do (or all items on a later day).
  String itemsBody(List<String> items);

  /// An own time with nothing in it.
  String emptyStartBody(String time);
}

/// What the routine looks like for planning nudges.
class RoutineNudgeInput {
  const RoutineNudgeInput({
    required this.now,
    required this.times,
    required this.names,
    required this.itemTitles,
    required this.pendingToday,
    required this.markedToday,
    required this.skippedToday,
    required this.withOwnReminder,
    required this.turnedOff,
    required this.prayersOf,
    required this.instantOf,
  });

  /// Now, as an instant.
  final DateTime now;

  /// The routine times the routine page lists.
  final List<RoutineTime> times;
  final Map<RoutineTimeKey, String> names;

  /// Every item of each time (a later day's nudge lists them all).
  final Map<RoutineTimeKey, List<String>> itemTitles;

  /// Today's not-done items of each time with items.
  final Map<RoutineTimeKey, List<String>> pendingToday;

  /// Empty own times already marked done / partial / skipped today.
  final Set<RoutineTimeKey> markedToday;

  /// Times the user skipped today from a nudge.
  final Set<RoutineTimeKey> skippedToday;

  /// Times with their own (manual) reminder: no automatic one.
  final Set<RoutineTimeKey> withOwnReminder;

  /// Times the user turned automatic reminders off for.
  final Set<RoutineTimeKey> turnedOff;

  /// The prayer times of a calendar day.
  final PrayerMinutes Function(DateTime day) prayersOf;

  /// The instant of [minute] (may pass 1440) after [day]'s 00:00 on the
  /// prayer location's clock.
  final DateTime Function(DateTime day, int minute) instantOf;
}

String _dayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// The nudges of [today] and the next days: one [routineNudgeLeadMinutes]
/// before each time starts, and one before it ends while items are left
/// (only for a time long enough for both). Nothing for a time that is done,
/// skipped, has its own reminder or is turned off; nothing in the past.
List<RoutineNudge> planRoutineNudges(
  RoutineNudgeInput input, {
  required DateTime today,
  required RoutineNudgeTexts texts,
  int days = routineNudgeDays,
  int lead = routineNudgeLeadMinutes,
}) {
  final nudges = <RoutineNudge>[];
  for (var offset = 0; offset < days; offset++) {
    final day = DateTime(today.year, today.month, today.day + offset);
    final next = DateTime(day.year, day.month, day.day + 1);
    final isToday = offset == 0;
    for (final time in input.times) {
      final key = time.key;
      if (input.withOwnReminder.contains(key) ||
          input.turnedOff.contains(key)) {
        continue;
      }
      if (!time.repeat.occursOn(day)) continue;
      if (isToday &&
          (input.skippedToday.contains(key) ||
              input.markedToday.contains(key))) {
        continue;
      }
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
      final name = input.names[key] ?? '';
      void add(String kind, int minute, String title, String body) {
        final at = input.instantOf(day, minute);
        if (!at.isAfter(input.now)) return;
        nudges.add(
          RoutineNudge(
            day: _dayKey(day),
            key: key.value,
            kind: kind,
            at: at,
            title: title,
            body: body,
          ),
        );
      }

      add(
        'start',
        span.start - lead,
        texts.startTitle(name, lead),
        all.isEmpty ? texts.emptyStartBody(name) : texts.itemsBody(left),
      );
      if (all.isNotEmpty && span.durationMinutes >= 2 * lead) {
        add(
          'end',
          span.end - lead,
          texts.endTitle(name, lead),
          texts.itemsBody(left),
        );
      }
    }
  }
  nudges.sort((a, b) => a.at.compareTo(b.at));
  return nudges;
}
