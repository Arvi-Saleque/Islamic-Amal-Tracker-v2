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

TimeOfDay? _prayerEndTimeForName(
  String name,
  DailyPrayerTimes times,
  DailyPrayerTimes? tomorrowTimes,
) {
  return switch (name) {
    'fajr' => times.sunrise,
    'dhuhr' => times.asr,
    'asr' => times.maghrib,
    'maghrib' => times.isha,
    'isha' => tomorrowTimes?.fajr ?? times.fajr,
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
