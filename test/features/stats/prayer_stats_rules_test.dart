import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/calendar_stats_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/day_detail_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/prayer_stats_rules.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/stats_models.dart';

import '../../helpers/prayer_repository_test_factory.dart';

DayPrayerRecord _record(
  String name, {
  FardStatus fard = FardStatus.notMarked,
  JamaatStatus jamaat = JamaatStatus.notApplicable,
  JumuahStatus? jumuah,
}) {
  return DayPrayerRecord(
    prayerName: name,
    displayNameKey: name,
    fardStatus: fard.value,
    punctualityStatus: PunctualityStatus.notApplicable.value,
    jamaatStatus: jamaat.value,
    sunnahBeforeStatus: null,
    sunnahAfterStatus: null,
    witrStatus: null,
    isJumuah: jumuah != null,
    jumuahStatus: jumuah?.value,
    note: null,
    loggedAt: null,
    completedAt: null,
  );
}

void main() {
  group('S5 prayer stats rules', () {
    test('an excused prayer scores 0 and leaves the total', () {
      final excused = _record('dhuhr', fard: FardStatus.excused);
      final excusedJumuah = _record('dhuhr', jumuah: JumuahStatus.excused);

      for (final record in [excused, excusedJumuah]) {
        expect(isPrayerExcused(record), isTrue);
        expect(isPrayerCompletedForStats(record), isFalse);
        expect(prayerStatsScore(record), 0.0);
      }
      expect(
        countablePrayers([excused, _record('asr'), excusedJumuah]).length,
        1,
      );
    });

    test('scores stay jamaat 1, alone 0.5, kaza 0.3', () {
      expect(
        prayerStatsScore(
          _record(
            'fajr',
            fard: FardStatus.prayed,
            jamaat: JamaatStatus.congregation,
          ),
        ),
        1.0,
      );
      expect(
        prayerStatsScore(
          _record('asr', fard: FardStatus.prayed, jamaat: JamaatStatus.alone),
        ),
        0.5,
      );
      expect(prayerStatsScore(_record('isha', fard: FardStatus.kaza)), 0.3);
      expect(prayerStatsScore(_record('isha', fard: FardStatus.missed)), 0.0);
      expect(
        prayerStatsScore(_record('dhuhr', jumuah: JumuahStatus.prayedJumuah)),
        1.0,
      );
    });

    test("Jumu'ah is 2 fard rakats, Dhuhr instead is 4", () {
      expect(
        prayerFardRakats(_record('dhuhr', jumuah: JumuahStatus.prayedJumuah)),
        2,
      );
      expect(
        prayerFardRakats(
          _record('dhuhr', jumuah: JumuahStatus.prayedDhuhrInstead),
        ),
        4,
      );
      expect(prayerFardRakats(_record('fajr')), 2);
      expect(prayerFardRakats(_record('dhuhr')), 4);
      expect(prayerFardRakats(_record('maghrib')), 3);
      expect(prayerFardRakats(_record('isha')), 4);
    });
  });

  group('S5 day stats from the database', () {
    late AppDatabase database;
    final date = DateTime(2026, 5, 16); // a Saturday

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      await database.seedInitialData();
    });

    tearDown(() async {
      await database.close();
    });

    Future<void> mark(
      Map<PrayerName, (FardStatus, JamaatStatus?)> marks,
    ) async {
      final prayers = buildTestPrayerRepository(database: database);
      await prayers.ensurePrayerLogsForDate(date);
      final logs = await prayers.getPrayerLogsForDate(date);
      for (final entry in marks.entries) {
        final log = logs.singleWhere((l) => l.prayerName == entry.key.value);
        final (fard, jamaat) = entry.value;
        await prayers.updateFardStatus(
          prayerLogId: log.id,
          fardStatus: fard,
          punctualityStatus: fard == FardStatus.prayed
              ? PunctualityStatus.onTime
              : null,
          jamaatStatus: jamaat,
        );
      }
    }

    test('an excused prayer is out of the prayer total and rakats', () async {
      await mark({
        PrayerName.fajr: (FardStatus.prayed, JamaatStatus.congregation),
        PrayerName.dhuhr: (FardStatus.excused, null),
        PrayerName.asr: (FardStatus.prayed, JamaatStatus.alone),
      });

      final day = (await CalendarStatsRepository(
        database,
      ).loadRange(date, date)).single;

      expect(day.prayerTargetCount, 4);
      expect(day.prayerCompletedCount, 2);
      expect(day.prayerScore, closeTo(1.5, 1e-9));
      expect(day.prayerFardCompletedRakats, 2 + 4);
    });

    test('a fully excused day has no prayer part in the day total', () async {
      await mark({
        for (final name in [
          PrayerName.fajr,
          PrayerName.dhuhr,
          PrayerName.asr,
          PrayerName.maghrib,
          PrayerName.isha,
        ])
          name: (FardStatus.excused, null),
      });

      final report = await DayDetailRepository(database).loadDay(date);
      final day = (await CalendarStatsRepository(
        database,
      ).loadRange(date, date)).single;

      expect(day.prayerTargetCount, 0);
      expect(day.prayerScore, 0.0);
      expect(
        report.summary.targetCount,
        report.amals.length +
            report.dhikrs.length +
            report.readings.length +
            report.reflections.length,
      );
    });
  });
}
