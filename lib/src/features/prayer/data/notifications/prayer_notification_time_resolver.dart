part of 'prayer_notification_scheduler.dart';

TimeOfDay? _prayerTimeForName(String name, DailyPrayerTimes times) {
  return switch (name) {
    'fajr' => times.fajr,
    'sunrise' => times.sunrise,
    'dhuhr' => times.dhuhr,
    'asr' => times.asr,
    'sunset' => times.maghrib,
    'maghrib' => times.maghrib,
    'isha' => times.isha,
    _ => null,
  };
}

TimeOfDay? _jamaahTimeForName(
  String name,
  DateTime date,
  JamaahSettings settings,
) {
  // Check override first
  final overrideTime = settings.getOverride(date, name);
  if (overrideTime != null) {
    return overrideTime;
  }

  // Friday Dhuhr uses Jumu'ah manual time if set
  if (name == 'dhuhr' && date.weekday == DateTime.friday) {
    final jumuahTime = settings.getRegular('jumuah');
    if (jumuahTime != null) {
      return jumuahTime;
    }
  }

  return settings.getRegular(name);
}

tz.TZDateTime _tzDateTimeForDay(
  DateTime date,
  int hour,
  int minute, {
  required String? timezone,
  int offsetMinutes = 0,
}) {
  return prayerWallClockDateTime(
    date: date,
    time: TimeOfDay(hour: hour, minute: minute),
    timezone: timezone,
    offsetMinutes: offsetMinutes,
    fallback: tz.local,
  );
}

DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
