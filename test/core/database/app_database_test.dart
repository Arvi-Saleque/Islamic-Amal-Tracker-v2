import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('seeds fixed prayer definitions with Witr under Isha', () async {
    await database.seedInitialData();

    final prayers = await database.select(database.prayerDefinitions).get();
    final isha = prayers.singleWhere(
      (prayer) => prayer.prayerName == PrayerName.isha.value,
    );
    final dhuhr = prayers.singleWhere(
      (prayer) => prayer.prayerName == PrayerName.dhuhr.value,
    );

    expect(prayers, hasLength(5));
    expect(dhuhr.fardRakat, 4);
    expect(dhuhr.sunnahBeforeRakat, 4);
    expect(dhuhr.sunnahAfterRakat, 2);
    expect(isha.hasWitr, isTrue);
    expect(isha.witrRakat, 3);
  });

  test('seeds dynamic default categories for every tracker section', () async {
    await database.seedInitialData();

    final categories = await database.select(database.trackerCategories).get();

    expect(categories, hasLength(28));
    expect(
      categories.where(
        (category) => category.section == TrackerSection.dailyAmal.value,
      ),
      hasLength(9),
    );
    expect(
      categories.where(
        (category) => category.section == TrackerSection.dhikr.value,
      ),
      hasLength(6),
    );
    expect(
      categories.where(
        (category) => category.section == TrackerSection.reading.value,
      ),
      hasLength(6),
    );
    expect(
      categories.where(
        (category) => category.section == TrackerSection.gunah.value,
      ),
      hasLength(7),
    );
  });

  test('seeds curated dua categories and Quranic dua entries', () async {
    await database.seedInitialData();

    final categories = await database.select(database.duaCategories).get();
    final entries = await database.select(database.duaEntries).get();
    final rabbanaAtina = entries.singleWhere(
      (entry) => entry.id == 'dua_rabbana_atina',
    );

    expect(categories, hasLength(5));
    expect(entries, hasLength(31));
    expect(rabbanaAtina.sourceReference, 'Quran 2:201');
    expect(rabbanaAtina.arabicText, contains('رَبَّنَا'));
  });

  test('prayer logs default to sync-ready unmarked states', () async {
    final now = DateTime.now();

    await database
        .into(database.prayerLogs)
        .insert(
          PrayerLogsCompanion.insert(
            id: 'prayer_log_fajr_today',
            prayerDate: DateTime(now.year, now.month, now.day),
            prayerName: PrayerName.fajr.value,
            fardRakat: 2,
            createdAt: now,
            updatedAt: now,
          ),
        );

    final log = await database.select(database.prayerLogs).getSingle();

    expect(log.fardStatus, FardStatus.notMarked.value);
    expect(log.punctualityStatus, PunctualityStatus.notApplicable.value);
    expect(log.jamaatStatus, JamaatStatus.notApplicable.value);
    expect(log.jumuahStatus, JumuahStatus.notMarked.value);
    expect(log.syncStatus, SyncStatus.localOnly.value);
    expect(log.isArchived, isFalse);
  });

  test('dhikr logs support open-ended targets', () async {
    await database.seedInitialData();
    final now = DateTime.now();
    final dhikrCategory =
        await (database.select(database.trackerCategories)
              ..where(
                (category) =>
                    category.section.equals(TrackerSection.dhikr.value),
              )
              ..limit(1))
            .getSingle();

    await database
        .into(database.trackerItems)
        .insert(
          TrackerItemsCompanion.insert(
            id: 'tracker_item_open_dhikr',
            section: TrackerSection.dhikr.value,
            categoryId: dhikrCategory.id,
            title: 'Open Durood',
            trackerType: TrackerType.counter.value,
            iconKey: 'repeat',
            colorToken: 'dhikr',
            sortOrder: 1,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await database
        .into(database.dhikrLogs)
        .insert(
          DhikrLogsCompanion.insert(
            id: 'dhikr_log_open_dhikr_today',
            trackerItemId: 'tracker_item_open_dhikr',
            logDate: DateTime(now.year, now.month, now.day),
            completedCount: const Value(33),
            createdAt: now,
            updatedAt: now,
          ),
        );

    final log = await database.select(database.dhikrLogs).getSingle();

    expect(log.targetCount, isNull);
    expect(log.completedCount, 33);
  });
}
