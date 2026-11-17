import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/utils/app_date_utils.dart';

// Takbir-e-ula 40 days (gender plan J4, 2026-11-17). Tirmidhi 241: whoever
// prays forty days for Allah in congregation, catching the first takbir,
// has two freedoms written for him: from the Fire and from hypocrisy.
// A day counts when all five fard prayers were marked takbir-e-ula (or
// Jumu'ah prayed in congregation); one day without it starts again.

const takbirUlaGoalDays = 40;

const _fardPrayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// Prayed in congregation from the first takbir (no rakat missed), on time.
bool isTakbirUlaLog(PrayerLog log) {
  if (log.deletedAt != null) return false;
  if (log.isJumuah) {
    return log.jumuahStatus == JumuahStatus.prayedJumuah.value;
  }
  return log.fardStatus == FardStatus.prayed.value &&
      log.jamaatStatus == JamaatStatus.congregation.value &&
      log.punctualityStatus != PunctualityStatus.lateWithinTime.value;
}

class TakbirUlaProgress {
  const TakbirUlaProgress({
    required this.streakDays,
    required this.todayCount,
    this.todayTotal = 5,
  });

  /// Full days in a row (today included once all five are done).
  final int streakDays;

  /// Today's prayers with takbir-e-ula so far.
  final int todayCount;
  final int todayTotal;

  bool get reachedGoal => streakDays >= takbirUlaGoalDays;
}

/// The streak and today's count from [logs] (any days, in any order).
TakbirUlaProgress takbirUlaProgress(List<PrayerLog> logs, DateTime today) {
  final byDay = <DateTime, Map<String, PrayerLog>>{};
  for (final log in logs) {
    if (log.deletedAt != null) continue;
    final day = AppDateUtils.dateOnly(log.prayerDate);
    byDay.putIfAbsent(day, () => {})[log.prayerName] = log;
  }

  int countOn(DateTime day) {
    final prayers = byDay[AppDateUtils.dateOnly(day)] ?? const {};
    return _fardPrayers
        .where(
          (name) => prayers[name] != null && isTakbirUlaLog(prayers[name]!),
        )
        .length;
  }

  bool fullDay(DateTime day) => countOn(day) == _fardPrayers.length;

  final todayDate = AppDateUtils.dateOnly(today);
  final todayCount = countOn(todayDate);
  // Today still in progress does not break the streak.
  var day = todayCount == _fardPrayers.length
      ? todayDate
      : DateTime(todayDate.year, todayDate.month, todayDate.day - 1);
  var streak = 0;
  while (fullDay(day)) {
    streak++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return TakbirUlaProgress(streakDays: streak, todayCount: todayCount);
}
