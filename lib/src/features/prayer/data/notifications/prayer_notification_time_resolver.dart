part of 'prayer_notification_scheduler.dart';

TimeOfDay? _prayerTimeForName(String name, DailyPrayerTimes times) {
  return switch (name) {
    'fajr' => times.fajr,
    'dhuhr' => times.dhuhr,
    'asr' => times.asr,
    'maghrib' => times.maghrib,
    'isha' => times.isha,
    _ => null,
  };
}

tz.TZDateTime _tzDateTimeForDay(
  DateTime date,
  int hour,
  int minute, {
  int offsetMinutes = 0,
}) {
  final base = tz.TZDateTime(
    tz.local,
    date.year,
    date.month,
    date.day,
    hour,
    minute,
  );
  return offsetMinutes == 0 ? base : base.add(Duration(minutes: offsetMinutes));
}

DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
