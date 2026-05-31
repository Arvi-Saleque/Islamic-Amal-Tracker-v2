import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/progress_reports/data/reports_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';
import '../../helpers/prayer_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late PrayerRepository prayerRepository;
  late TrackerRepository trackerRepository;
  late ReportsRepository reportsRepository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    final idGenerator = IdGenerator();
    prayerRepository = buildTestPrayerRepository(
      database: database,
      idGenerator: idGenerator,
    );
    trackerRepository = buildTestTrackerRepository(
      database: database,
      idGenerator: idGenerator,
    );
    reportsRepository = ReportsRepository(database: database);
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  test('summarizes daily section progress', () async {
    final date = DateTime(2026, 5, 16);
    await prayerRepository.ensurePrayerLogsForDate(date);
    final prayerLogs = await prayerRepository
        .watchPrayerLogsForDate(date)
        .first;
    await prayerRepository.updateFardStatus(
      prayerLogId: prayerLogs.first.id,
      fardStatus: FardStatus.prayed,
      punctualityStatus: PunctualityStatus.onTime,
      jamaatStatus: JamaatStatus.congregation,
    );

    final amalCategory = (await trackerRepository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final amalId = await trackerRepository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: amalCategory.id,
      title: 'Read Surah Mulk',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    await trackerRepository.setDailyAmalCompletion(
      trackerItemId: amalId,
      date: date,
      isCompleted: true,
    );

    final dhikrCategory = (await trackerRepository.getCategories(
      TrackerSection.dhikr,
    )).first;
    final dhikrId = await trackerRepository.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: dhikrCategory.id,
      title: 'Durood',
      trackerType: TrackerType.counter,
      targetValue: 100,
      unit: 'count',
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );
    await trackerRepository.addDhikrCount(
      trackerItemId: dhikrId,
      date: date,
      amount: 25,
      targetCount: 100,
    );

    final summary = await reportsRepository.loadSummary(date);

    expect(summary.daily.prayer.completed, 1);
    expect(summary.daily.prayer.total, 5);
    expect(summary.daily.dailyAmal.completed, 1);
    expect(summary.daily.dailyAmal.total, 1);
    expect(summary.daily.dhikr.completed, 25);
    expect(summary.daily.dhikr.total, 100);
  });

  test(
    'counts active days and comeback streaks without judgment language',
    () async {
      final today = DateTime(2026, 5, 16);
      final yesterday = DateTime(2026, 5, 15);
      final category = (await trackerRepository.getCategories(
        TrackerSection.dailyAmal,
      )).first;
      final itemId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: 'Give sadaqah',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      await trackerRepository.setDailyAmalCompletion(
        trackerItemId: itemId,
        date: yesterday,
        isCompleted: true,
      );
      await trackerRepository.setDailyAmalCompletion(
        trackerItemId: itemId,
        date: today,
        isCompleted: true,
      );

      final summary = await reportsRepository.loadSummary(today);

      expect(summary.week.activeDays, 2);
      expect(summary.week.bestStretch, 2);
      expect(summary.streak.currentDays, 2);
      expect(summary.streak.bestDays, 2);
    },
  );

  test('counts completed Jumuah as prayer progress', () async {
    final friday = DateTime(2026, 5, 15);

    await prayerRepository.ensurePrayerLogsForDate(
      friday,
      jumuahTrackingEnabled: true,
    );
    final jumuah = (await prayerRepository.getPrayerLogsForDate(
      friday,
    )).singleWhere((log) => log.isJumuah);

    await prayerRepository.updateJumuahStatus(
      prayerLogId: jumuah.id,
      status: JumuahStatus.prayedJumuah,
    );

    final summary = await reportsRepository.loadSummary(friday);

    expect(summary.daily.prayer.completed, 1);
    expect(summary.daily.prayer.total, 5);
    expect(summary.week.activeDays, 1);
  });
}
