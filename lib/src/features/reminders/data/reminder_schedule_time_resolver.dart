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
