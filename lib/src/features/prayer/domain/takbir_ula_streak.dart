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
  return isTakbirUlaMark(
    isJumuah: log.isJumuah,
    jumuahStatus: log.jumuahStatus,
    fardStatus: log.fardStatus,
    jamaatStatus: log.jamaatStatus,
    punctualityStatus: log.punctualityStatus,
  );
}

/// The rule of [isTakbirUlaLog] on the marks alone (the Stats day detail
/// has the marks, not the log row).
bool isTakbirUlaMark({
  required bool isJumuah,
  required String? jumuahStatus,
  required String fardStatus,
  required String jamaatStatus,
  required String punctualityStatus,
}) {
  if (isJumuah) {
    return jumuahStatus == JumuahStatus.prayedJumuah.value;
  }
  return fardStatus == FardStatus.prayed.value &&
      jamaatStatus == JamaatStatus.congregation.value &&
      punctualityStatus != PunctualityStatus.lateWithinTime.value;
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

/// Takbir-e-ula in one Stats period (a day, a week or a month).
class TakbirUlaPeriod {
  const TakbirUlaPeriod({
    required this.prayerCount,
    required this.prayerTotal,
    required this.fullDays,
    required this.dayCount,
  });

  /// Fard prayers with takbir-e-ula in the period.
  final int prayerCount;

  /// Five for each day of the period up to today.
  final int prayerTotal;

  /// Days with all five.
  final int fullDays;

  /// Days of the period up to today.
  final int dayCount;
}

/// Counts [logs] from [start] to [end] (calendar days, both included). Days
/// after [today] are left out, so a week still running is not shown as
/// missed.
TakbirUlaPeriod takbirUlaPeriod(
  List<PrayerLog> logs, {
  required DateTime start,
  required DateTime end,
  required DateTime today,
}) {
  final first = AppDateUtils.dateOnly(start);
  final todayDate = AppDateUtils.dateOnly(today);
  var last = AppDateUtils.dateOnly(end);
  if (last.isAfter(todayDate)) last = todayDate;

  final perDay = <DateTime, Set<String>>{};
  for (final log in logs) {
    if (!isTakbirUlaLog(log)) continue;
    if (!_fardPrayers.contains(log.prayerName)) continue;
    final day = AppDateUtils.dateOnly(log.prayerDate);
    if (day.isBefore(first) || day.isAfter(last)) continue;
    perDay.putIfAbsent(day, () => <String>{}).add(log.prayerName);
  }

  var dayCount = 0;
  for (
    var day = first;
    !day.isAfter(last);
    day = DateTime(day.year, day.month, day.day + 1)
  ) {
    dayCount++;
  }

  return TakbirUlaPeriod(
    prayerCount: perDay.values.fold(0, (sum, names) => sum + names.length),
    prayerTotal: dayCount * _fardPrayers.length,
    fullDays: perDay.values
        .where((names) => names.length == _fardPrayers.length)
        .length,
    dayCount: dayCount,
  );
}
