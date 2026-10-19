import 'package:timezone/timezone.dart' as tz;

/// Returns the next occurrence of a local wall-clock time.
///
/// Calendar fields are reconstructed for the next day so the selected hour
/// remains stable when the UTC offset changes for daylight-saving time.
tz.TZDateTime nextReminderWallClockTime({
  required tz.Location location,
  required tz.TZDateTime now,
  required int hour,
  required int minute,
}) {
  var scheduled = tz.TZDateTime(
    location,
    now.year,
    now.month,
    now.day,
    hour,
    minute,
  );
  if (!scheduled.isAfter(now)) {
    scheduled = _wallClockDate(
      location: location,
      date: scheduled,
      daysAhead: 1,
      hour: hour,
      minute: minute,
    );
  }
  return scheduled;
}

tz.TZDateTime nextReminderWeekdayWallClockTime({
  required tz.Location location,
  required tz.TZDateTime now,
  required int weekday,
  required int hour,
  required int minute,
}) {
  var scheduled = nextReminderWallClockTime(
    location: location,
    now: now,
    hour: hour,
    minute: minute,
  );
  while (scheduled.weekday != weekday) {
    scheduled = _wallClockDate(
      location: location,
      date: scheduled,
      daysAhead: 1,
      hour: hour,
      minute: minute,
    );
  }
  return scheduled;
}

List<tz.TZDateTime> nextFixedReminderOccurrences({
  required tz.Location location,
  required tz.TZDateTime now,
  required int hour,
  required int minute,
  required Set<int> weekdays,
  required int maxOccurrences,
}) {
  if (maxOccurrences <= 0) return const [];

  final occurrences = <tz.TZDateTime>[];
  var checkDate = tz.TZDateTime(
    location,
    now.year,
    now.month,
    now.day,
    hour,
    minute,
  );
  while (occurrences.length < maxOccurrences) {
    if (checkDate.isAfter(now) &&
        (weekdays.isEmpty || weekdays.contains(checkDate.weekday))) {
      occurrences.add(checkDate);
    }
    checkDate = _wallClockDate(
      location: location,
      date: checkDate,
      daysAhead: 1,
      hour: hour,
      minute: minute,
    );
  }
  return List.unmodifiable(occurrences);
}

/// Occurrences of a fixed-time reminder within the next [days] days (up to
/// and including the same moment [days] days from now).
///
/// Strong alarms use this window: every time one fires, native code
/// schedules the same wall-clock time one week later, so a 7-day window keeps
/// daily and weekly rules rolling even if the app is never opened again.
List<tz.TZDateTime> nextFixedReminderOccurrencesWithinDays({
  required tz.Location location,
  required tz.TZDateTime now,
  required int hour,
  required int minute,
  required Set<int> weekdays,
  required int days,
}) {
  if (days <= 0) return const [];
  final horizon = tz.TZDateTime(
    location,
    now.year,
    now.month,
    now.day + days,
    now.hour,
    now.minute,
    now.second,
    now.millisecond,
  );
  return List.unmodifiable(
    nextFixedReminderOccurrences(
      location: location,
      now: now,
      hour: hour,
      minute: minute,
      weekdays: weekdays,
      maxOccurrences: days,
    ).where((occurrence) => !occurrence.isAfter(horizon)),
  );
}

tz.TZDateTime _wallClockDate({
  required tz.Location location,
  required DateTime date,
  required int daysAhead,
  required int hour,
  required int minute,
}) {
  return tz.TZDateTime(
    location,
    date.year,
    date.month,
    date.day + daysAhead,
    hour,
    minute,
  );
}
