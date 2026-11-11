import 'package:flutter/foundation.dart';

/// iOS keeps at most 64 pending local notifications per app; what goes over
/// is dropped without an error. Android has no such limit. A repeating
/// (daily or weekly) notification takes one place however long it runs, a
/// dated one takes a place of its own.
///
/// The places are shared out like this:
/// - every fixed-time reminder (one per daily rule, one per weekday of a
///   weekly rule) always gets its place;
/// - the focus timer, the automatic routine reminders, the Durood and
///   Istighfar reminders and the odd ones (weekly review, the "open the
///   app" notice, a snooze, a test) get the fixed shares below;
/// - prayer-linked reminders, which need a place per rule per day, get the
///   rest: as many whole days ahead as fit, at most the Android window.
const iosPendingNotificationLimit = 64;

/// The running timer's status notification plus its coming phase changes.
const iosFocusTimerSlots = 8;

/// Automatic routine reminders: the nearest ones win.
const iosRoutineNudgeSlots = 8;

/// Durood/Istighfar: every reminder time of the day is one daily repeating
/// notification, so a day with more times is thinned out to this many.
const iosDhikrSlots = 14;

/// Weekly review (2), the prayer window notice (1), a snooze or a test.
const iosSpareSlots = 4;

/// True where pending notifications are limited (iOS).
bool get limitsPendingNotifications =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// Places taken by fixed-time reminders. [weekdaysPerRule] has, for every
/// enabled fixed-time rule, the number of weekdays it rings on; 0 means
/// every day (one daily notification).
int repeatingNotificationCount(Iterable<int> weekdaysPerRule) {
  var count = 0;
  for (final weekdays in weekdaysPerRule) {
    count += weekdays <= 0 ? 1 : weekdays;
  }
  return count;
}

/// How many days ahead prayer-linked reminders fit on iOS: at least one day
/// (today's reminders matter most), at most [maxDays].
int iosPrayerWindowDays({
  required int rulesPerDay,
  required int repeatingReminders,
  required int maxDays,
}) {
  if (rulesPerDay <= 0) return maxDays;
  final free =
      iosPendingNotificationLimit -
      iosFocusTimerSlots -
      iosRoutineNudgeSlots -
      iosDhikrSlots -
      iosSpareSlots -
      repeatingReminders;
  final days = free ~/ rulesPerDay;
  if (days < 1) return 1;
  return days > maxDays ? maxDays : days;
}

/// [iosPrayerWindowDays] on iOS, the whole window elsewhere.
int prayerWindowDaysFor({
  required int rulesPerDay,
  required int repeatingReminders,
  required int maxDays,
}) => limitsPendingNotifications
    ? iosPrayerWindowDays(
        rulesPerDay: rulesPerDay,
        repeatingReminders: repeatingReminders,
        maxDays: maxDays,
      )
    : maxDays;

/// The [limit] items that come first in time, in time order. The rest are
/// planned again the next time the app runs.
List<T> nearestWithinBudget<T>(
  Iterable<T> items,
  DateTime Function(T item) at,
  int limit,
) {
  final sorted = items.toList()..sort((a, b) => at(a).compareTo(at(b)));
  return sorted.length <= limit ? sorted : sorted.sublist(0, limit);
}

/// Routine reminders to schedule: all of them, or the nearest on iOS.
List<T> routineNudgesWithinBudget<T>(
  List<T> nudges,
  DateTime Function(T nudge) at,
) => limitsPendingNotifications
    ? nearestWithinBudget(nudges, at, iosRoutineNudgeSlots)
    : nudges;

/// Coming focus timer phase changes to schedule: [otherwise] of them, or
/// what the timer's share holds on iOS (one place is the status itself).
int focusBoundaryLimit(int otherwise) {
  if (!limitsPendingNotifications) return otherwise;
  const share = iosFocusTimerSlots - 1;
  return share < otherwise ? share : otherwise;
}
