import '../../../core/database/database_enums.dart';
import 'stats_models.dart';

// Stats rules for one fard prayer (or Jumu'ah) record. Shared by the day
// detail, calendar, period and stats screens so they all agree.
//
// User's decisions (2026-10-27):
// - An excused prayer scores nothing and is left out of the totals (it does
//   not lower the percentage and a fully excused day keeps the streak).
// - Scores: in congregation 1, alone 0.5, kaza 0.3, Jumu'ah or Dhuhr instead 1.
// - 2026-11-17: late within the time 0.5; a woman on time 1 (see
//   [prayedFardScore]); in congregation as masbuq 0.8.
// - Jumu'ah is 2 fard rakats; Dhuhr prayed instead of Jumu'ah is 4.

bool isPrayerExcused(DayPrayerRecord record) {
  return record.isJumuah
      ? record.jumuahStatus == JumuahStatus.excused.value
      : record.fardStatus == FardStatus.excused.value;
}

/// The prayers that count towards the day's prayer total (not excused).
List<DayPrayerRecord> countablePrayers(Iterable<DayPrayerRecord> prayers) {
  return prayers.where((record) => !isPrayerExcused(record)).toList();
}

/// Prayed (on time or kaza), or Jumu'ah / Dhuhr instead. Excused is not.
bool isPrayerCompletedForStats(DayPrayerRecord record) {
  if (record.isJumuah) {
    return record.jumuahStatus == JumuahStatus.prayedJumuah.value ||
        record.jumuahStatus == JumuahStatus.prayedDhuhrInstead.value;
  }
  return record.fardStatus == FardStatus.prayed.value ||
      record.fardStatus == FardStatus.kaza.value;
}

double prayerStatsScore(DayPrayerRecord record) {
  if (!isPrayerCompletedForStats(record)) return 0.0;
  return prayedFardScore(
    isJumuah: record.isJumuah,
    fardStatus: record.fardStatus,
    punctualityStatus: record.punctualityStatus,
    jamaatStatus: record.jamaatStatus,
  );
}

/// The score of a fard that was prayed (on time or kaza), or of a Jumu'ah
/// prayed (Jumu'ah or Dhuhr instead). Also used by the prayer page's day
/// progress so both agree.
///
/// 2026-11-17 (gender plan): late within the time is 0.5 for everyone; a
/// woman's prayer on time is stored with congregation `not_applicable` and
/// scores 1 (congregation does not apply to her).
double prayedFardScore({
  required bool isJumuah,
  required String fardStatus,
  required String punctualityStatus,
  required String jamaatStatus,
}) {
  if (isJumuah) return 1.0;
  if (fardStatus == FardStatus.kaza.value) return 0.3;
  if (jamaatStatus == JamaatStatus.congregation.value) return 1.0;
  // Masbuq: in congregation, a rakat missed (gender plan J2).
  if (jamaatStatus == JamaatStatus.congregationMasbuq.value) return 0.8;
  if (punctualityStatus == PunctualityStatus.lateWithinTime.value) return 0.5;
  if (jamaatStatus == JamaatStatus.alone.value) return 0.5;
  return 1.0;
}

double prayerStatsScoreTotal(Iterable<DayPrayerRecord> prayers) {
  return prayers.fold<double>(
    0.0,
    (sum, record) => sum + prayerStatsScore(record),
  );
}

/// Fard rakats of the prayer when it was prayed.
int prayerFardRakats(DayPrayerRecord record) {
  if (record.isJumuah) {
    return record.jumuahStatus == JumuahStatus.prayedJumuah.value ? 2 : 4;
  }
  return switch (record.prayerName) {
    'fajr' => 2,
    'maghrib' => 3,
    _ => 4,
  };
}
