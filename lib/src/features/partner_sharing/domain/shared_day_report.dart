import '../../stats/data/day_detail/day_detail_repository.dart';
import '../../stats/data/prayer_stats_rules.dart';
import '../../stats/data/stats_models.dart';
import '../data/partner_access_models.dart';

/// The five daily prayers in order.
const sharedPrayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// A friend's day in the shapes the Stats day detail uses, so the cards and
/// the day % follow the same rules as the user's own Stats.
DayDetailReport sharedDayReport(SharedDay day, SharedDays shared) {
  final prayers = shared.shares(PartnerAccessScope.prayer)
      ? sharedPrayerRecords(
          day,
          jamaatShared: shared.shares(PartnerAccessScope.jamaat),
        )
      : const <DayPrayerRecord>[];
  final amals = [for (final item in day.amal) _amalRecord(item)];
  final dhikrs = [for (final item in day.dhikr) _dhikrRecord(item)];
  final readings = [for (final item in day.reading) _readingRecord(item)];
  final kaza = [
    for (final item in day.kaza)
      DayKazaRecord(
        prayerName: item.key,
        completedCount: item.count,
        targetCount: null,
        note: null,
        loggedAt: null,
      ),
  ];
  return DayDetailReport(
    date: day.date,
    summary: buildDayOverallSummary(
      prayers: prayers,
      amals: amals,
      dhikrs: dhikrs,
      readings: readings,
    ),
    prayers: prayers,
    amals: amals,
    dhikrs: dhikrs,
    readings: readings,
    reflections: const [],
    kazaLogs: kaza,
  );
}

/// The five prayers of [day]; one without a row is "not marked". Without
/// the jamaat part a prayer has no jamaat status (scored like a sister's:
/// on time counts in full), so the % does not tell what was not shared.
List<DayPrayerRecord> sharedPrayerRecords(
  SharedDay day, {
  required bool jamaatShared,
}) {
  final byKey = {for (final prayer in day.prayers) prayer.key: prayer};
  return [
    for (final key in sharedPrayerKeys)
      _prayerRecord(key, byKey[key], jamaatShared: jamaatShared),
  ];
}

DayPrayerRecord _prayerRecord(
  String key,
  SharedPrayer? prayer, {
  required bool jamaatShared,
}) {
  return DayPrayerRecord(
    prayerName: key,
    displayNameKey: key,
    fardStatus: prayer?.fard ?? 'not_marked',
    punctualityStatus: prayer?.punctuality ?? 'on_time',
    jamaatStatus: jamaatShared ? (prayer?.jamaat ?? 'alone') : 'not_applicable',
    sunnahBeforeStatus: prayer?.sunnahBefore,
    sunnahAfterStatus: prayer?.sunnahAfter,
    witrStatus: prayer?.witr,
    isJumuah: prayer?.isJumuah ?? false,
    jumuahStatus: prayer?.jumuah,
    note: null,
    loggedAt: prayer?.at,
    completedAt: prayer?.at,
  );
}

DayAmalRecord _amalRecord(SharedItem item) {
  final target = item.target;
  final value = item.value ?? (item.done ? 1.0 : 0.0);
  final progress = item.done
      ? 1.0
      : target != null && target > 0
      ? (value / target).clamp(0.0, 1.0).toDouble()
      : 0.0;
  return DayAmalRecord(
    trackerItemId: item.id,
    title: item.title,
    categoryName: null,
    iconKey: null,
    colorToken: null,
    trackerType: target != null && target > 1 ? 'count' : 'boolean',
    completedValue: value,
    targetValue: target,
    unit: item.unit,
    isCompleted: item.done,
    isPartial: !item.done && progress > 0,
    progress: progress,
    note: null,
    loggedAt: null,
    completedAt: null,
  );
}

DayDhikrRecord _dhikrRecord(SharedItem item) {
  final count = (item.value ?? 0).round();
  final target = item.target?.round();
  final progress = target != null && target > 0
      ? (count / target).clamp(0.0, 1.0).toDouble()
      : (count > 0 ? 1.0 : 0.0);
  final completed = target != null && target > 0 ? count >= target : count > 0;
  return DayDhikrRecord(
    trackerItemId: item.id,
    title: item.title,
    categoryName: null,
    iconKey: null,
    colorToken: null,
    completedCount: count,
    targetCount: target,
    sessionCount: 0,
    progress: progress,
    isCompleted: completed,
    isPartial: !completed && count > 0,
    unit: item.unit ?? '',
    loggedAt: null,
    completedAt: null,
  );
}

DayReadingRecord _readingRecord(SharedItem item) {
  final value = item.value ?? 0;
  final target = item.target;
  final progress = target != null && target > 0
      ? (value / target).clamp(0.0, 1.0).toDouble()
      : (value > 0 ? 1.0 : 0.0);
  final completed = progress >= 1;
  return DayReadingRecord(
    trackerItemId: item.id,
    title: item.title,
    categoryName: null,
    iconKey: null,
    colorToken: null,
    completedValue: value,
    targetValue: target,
    unit: item.unit,
    pagesRead: null,
    minutesRead: item.minutes,
    progress: progress,
    isCompleted: completed,
    isPartial: !completed && value > 0,
    note: null,
    loggedAt: null,
    completedAt: null,
  );
}

/// Counts for the summary tiles of a shared day.
final class SharedDayCounts {
  const SharedDayCounts({
    required this.prayersDone,
    required this.prayersCounted,
    required this.amalDone,
    required this.amalTotal,
    required this.dhikrDone,
    required this.dhikrTotal,
    required this.readingMinutes,
    required this.readingDone,
    required this.readingTotal,
  });

  factory SharedDayCounts.of(DayDetailReport report) {
    final counted = countablePrayers(report.prayers);
    var minutes = 0;
    for (final reading in report.readings) {
      minutes += reading.minutesRead ?? 0;
    }
    return SharedDayCounts(
      prayersDone: counted.where(isPrayerCompletedForStats).length,
      prayersCounted: counted.length,
      amalDone: report.amals.where((item) => item.isCompleted).length,
      amalTotal: report.amals.length,
      dhikrDone: report.dhikrs.where((item) => item.isCompleted).length,
      dhikrTotal: report.dhikrs.length,
      readingMinutes: minutes,
      readingDone: report.readings.where((item) => item.isCompleted).length,
      readingTotal: report.readings.length,
    );
  }

  final int prayersDone;
  final int prayersCounted;
  final int amalDone;
  final int amalTotal;
  final int dhikrDone;
  final int dhikrTotal;
  final int readingMinutes;
  final int readingDone;
  final int readingTotal;
}
