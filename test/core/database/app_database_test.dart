import 'package:drift/drift.dart' show QueryRow, Value;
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

    final acceptanceOfDeeds = entries.singleWhere(
      (entry) => entry.id == 'quranic_dua_baqarah_002_127_acceptance_of_deeds',
    );
    final maidahTruth = entries.singleWhere(
      (entry) => entry.id == 'quranic_dua_almaidah_005_083_tears_truth',
    );
    final maidahHalalProvision = entries.singleWhere(
      (entry) =>
          entry.id == 'quranic_dua_almaidah_005_088_halal_provision_taqwa',
    );
    final isaHeavenlyProvision = entries.singleWhere(
      (entry) =>
          entry.id == 'quranic_dua_almaidah_005_114_isa_heavenly_provision',
    );
    final allahAloneProtector = entries.singleWhere(
      (entry) => entry.id == 'quranic_dua_alanam_006_014_allah_alone_protector',
    );
    final allahGreatestWitness = entries.singleWhere(
      (entry) =>
          entry.id == 'quranic_dua_alanam_006_019_allah_greatest_witness',
    );
    final allahDeliversDistress = entries.singleWhere(
      (entry) =>
          entry.id == 'quranic_dua_alanam_006_064_allah_delivers_distress',
    );
    final faithUnmixedSecurity = entries.singleWhere(
      (entry) =>
          entry.id == 'quranic_dua_alanam_006_082_faith_unmixed_security',
    );
    final avoidOpenHiddenSin = entries.singleWhere(
      (entry) => entry.id == 'quranic_dua_alanam_006_120_avoid_open_hidden_sin',
    );
    final ranksSuccessionTest = entries.singleWhere(
      (entry) => entry.id == 'quranic_dua_alanam_006_165_ranks_succession_test',
    );
    final straightReligionIbrahim = entries.singleWhere(
      (entry) =>
          entry.id == 'quranic_dua_alanam_006_161_straight_religion_ibrahim',
    );
    final followRevelationAvoidShaytan = entries.singleWhere(
      (entry) =>
          entry.id ==
          'quranic_dua_alaraf_007_003_follow_revelation_avoid_shaytan',
    );

    expect(categories, hasLength(17));
    expect(entries, hasLength(829));
    expect(rabbanaAtina.sourceReference, 'Quran 2:201');
    expect(acceptanceOfDeeds.sourceReference, 'Surah Al-Baqarah 2:127');
    expect(acceptanceOfDeeds.metadataJson, contains('"juz_no": 1'));
    expect(maidahTruth.sourceReference, "Surah Al-Ma'idah 5:83");
    expect(maidahTruth.metadataJson, contains('"index_id": "para_07_duas"'));
    expect(maidahHalalProvision.sourceReference, "Surah Al-Ma'idah 5:88");
    expect(isaHeavenlyProvision.sourceReference, "Surah Al-Ma'idah 5:114");
    expect(allahAloneProtector.sourceReference, "Surah Al-An'am 6:14");
    expect(allahGreatestWitness.sourceReference, "Surah Al-An'am 6:19");
    expect(allahDeliversDistress.sourceReference, "Surah Al-An'am 6:64");
    expect(faithUnmixedSecurity.sourceReference, "Surah Al-An'am 6:82");
    expect(avoidOpenHiddenSin.sourceReference, "Surah Al-An'am 6:120");
    expect(
      avoidOpenHiddenSin.metadataJson,
      contains('"index_id": "para_08_duas"'),
    );
    expect(ranksSuccessionTest.sourceReference, "Surah Al-An'am 6:165");
    expect(straightReligionIbrahim.sourceReference, "Surah Al-An'am 6:161");
    expect(followRevelationAvoidShaytan.sourceReference, "Surah Al-A'raf 7:3");
    expect(rabbanaAtina.arabicText, isNotEmpty);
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
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    final log = await database.select(database.prayerLogs).getSingle();

    expect(log.fardStatus, FardStatus.notMarked.value);
    expect(log.punctualityStatus, PunctualityStatus.notApplicable.value);
    expect(log.jamaatStatus, JamaatStatus.notApplicable.value);
    expect(log.jumuahStatus, JumuahStatus.notMarked.value);
    expect(log.syncStatus, SyncStatus.pending.value);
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
            createdAt: Value(now),
            updatedAt: Value(now),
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
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    final log = await database.select(database.dhikrLogs).getSingle();

    expect(log.targetCount, isNull);
    expect(log.completedCount, 33);
  });

  test('creates behavioral intelligence tables with query indexes', () async {
    final now = DateTime.now();
    final localDate = DateTime(now.year, now.month, now.day);

    await database
        .into(database.trackerActionEvents)
        .insert(
          TrackerActionEventsCompanion.insert(
            id: 'action_event_1',
            itemType: 'amal',
            actionType: 'completed',
            actionAt: now,
            actionDate: localDate,
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    await database
        .into(database.homeRecommendationEvents)
        .insert(
          HomeRecommendationEventsCompanion.insert(
            id: 'recommendation_event_1',
            shownAt: now,
            shownDate: localDate,
            recommendationType: 'personal_habit',
            targetType: const Value('amal'),
            reasonCode: 'after_fajr_habit',
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    await database
        .into(database.habitInsightCache)
        .insert(
          HabitInsightCacheCompanion.insert(
            id: 'habit_insight_1',
            insightType: 'item_usual_prayer_anchor',
            targetType: const Value('reading'),
            calculatedForDate: localDate,
            window: '30d',
            relatedPrayer: const Value('fajr'),
            countValue: const Value(12),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    await database
        .into(database.smartReminderEvents)
        .insert(
          SmartReminderEventsCompanion.insert(
            id: 'smart_reminder_event_1',
            targetType: 'amal',
            reminderType: 'fixed_time',
            scheduledFor: now,
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    final actionEvent = await database
        .select(database.trackerActionEvents)
        .getSingle();
    final insight = await database
        .select(database.habitInsightCache)
        .getSingle();
    final indexes = await _intelligenceIndexes(database);

    expect(actionEvent.syncStatus, SyncStatus.pending.value);
    expect(insight.countValue, 12);
    expect(insight.relatedPrayer, 'fajr');
    expect(indexes, hasLength(34));
  });

  test('migrates schema 14 databases without changing existing data', () async {
    await database.close();
    database = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (sqliteDatabase) {
          sqliteDatabase.execute('PRAGMA user_version = 14');
          sqliteDatabase.execute(
            'CREATE TABLE legacy_sentinel (id TEXT NOT NULL PRIMARY KEY)',
          );
          sqliteDatabase.execute(
            "INSERT INTO legacy_sentinel (id) VALUES ('keep_me')",
          );
        },
      ),
    );

    await database.select(database.trackerActionEvents).get();

    final sentinel = await database
        .customSelect('SELECT id FROM legacy_sentinel')
        .getSingle();
    final version = await database
        .customSelect('PRAGMA user_version')
        .getSingle();
    final newTables = await _intelligenceTables(database);

    expect(sentinel.read<String>('id'), 'keep_me');
    expect(version.read<int>('user_version'), 30);
    expect(newTables, hasLength(4));
  });

  test('migration adds only missing smart tables and preserves rows', () async {
    await database.close();
    database = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (sqliteDatabase) {
          sqliteDatabase.execute('PRAGMA user_version = 14');
          sqliteDatabase.execute('''
            CREATE TABLE tracker_action_events (
              id TEXT NOT NULL PRIMARY KEY,
              remote_id TEXT,
              user_id TEXT,
              item_type TEXT NOT NULL,
              item_id TEXT,
              action_type TEXT NOT NULL,
              action_at INTEGER NOT NULL,
              action_date INTEGER NOT NULL,
              related_prayer TEXT,
              routine_slot TEXT,
              source TEXT,
              value_delta REAL,
              value_before REAL,
              value_after REAL,
              metadata_json TEXT,
              sync_status TEXT NOT NULL DEFAULT 'local_only',
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL,
              deleted_at INTEGER
            )
          ''');
          sqliteDatabase.execute('''
            INSERT INTO tracker_action_events (
              id,
              item_type,
              action_type,
              action_at,
              action_date,
              created_at,
              updated_at
            ) VALUES (
              'existing_action',
              'amal',
              'completed',
              100,
              0,
              100,
              100
            )
          ''');
        },
      ),
    );

    final existingAction = await database
        .select(database.trackerActionEvents)
        .getSingle();
    final version = await database
        .customSelect('PRAGMA user_version')
        .getSingle();
    final smartTables = await _intelligenceTables(database);
    final indexes = await _intelligenceIndexes(database);

    expect(existingAction.id, 'existing_action');
    expect(existingAction.itemType, 'amal');
    expect(version.read<int>('user_version'), 30);
    expect(smartTables, hasLength(4));
    expect(indexes, hasLength(34));
  });

  test('migration preserves writable prayer, amal, and dhikr logs', () async {
    await database.select(database.prayerLogs).get();
    final logTableRows = await database.customSelect('''
      SELECT name, sql
      FROM sqlite_master
      WHERE type = 'table'
        AND name IN ('prayer_logs', 'daily_amal_logs', 'dhikr_logs')
    ''').get();
    final logTableSql = {
      for (final row in logTableRows)
        row.read<String>('name'): row.read<String>('sql'),
    };

    await database.close();
    database = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (sqliteDatabase) {
          for (final tableName in [
            'prayer_logs',
            'daily_amal_logs',
            'dhikr_logs',
          ]) {
            final dateColumn = tableName == 'prayer_logs'
                ? 'prayer_date'
                : 'log_date';
            final legacyCreateSql = logTableSql[tableName]!
                .replaceAll('remote_id TEXT NOT NULL', 'remote_id TEXT')
                .replaceAll('"remote_id" TEXT NOT NULL', '"remote_id" TEXT')
                .replaceAll('sync_status TEXT NOT NULL', 'sync_status TEXT')
                .replaceAll('"sync_status" TEXT NOT NULL', '"sync_status" TEXT')
                .replaceFirstMapped(
                  RegExp('("?$dateColumn"?)\\s+TEXT\\s+NOT\\s+NULL'),
                  (match) => '${match.group(1)} INTEGER NOT NULL',
                );

            sqliteDatabase.execute(legacyCreateSql);
          }
          sqliteDatabase.execute('''
            INSERT INTO prayer_logs (
              id,
              prayer_date,
              prayer_name,
              fard_rakat,
              created_at,
              updated_at
            ) VALUES (
              'legacy_prayer',
              100,
              'fajr',
              2,
              100,
              100
            )
          ''');
          sqliteDatabase.execute('''
            INSERT INTO daily_amal_logs (
              id,
              tracker_item_id,
              log_date,
              created_at,
              updated_at
            ) VALUES (
              'legacy_amal',
              'legacy_amal_item',
              100,
              100,
              100
            )
          ''');
          sqliteDatabase.execute('''
            INSERT INTO dhikr_logs (
              id,
              tracker_item_id,
              log_date,
              created_at,
              updated_at
            ) VALUES (
              'legacy_dhikr',
              'legacy_dhikr_item',
              100,
              100,
              100
            )
          ''');
          sqliteDatabase.execute('PRAGMA user_version = 14');
        },
      ),
    );

    await database.select(database.trackerActionEvents).get();

    final prayer = await database.select(database.prayerLogs).getSingle();
    final amal = await database.select(database.dailyAmalLogs).getSingle();
    final dhikr = await database.select(database.dhikrLogs).getSingle();

    expect(prayer.id, 'legacy_prayer');
    expect(amal.id, 'legacy_amal');
    expect(dhikr.id, 'legacy_dhikr');

    final now = DateTime(2026, 5, 16);
    await (database.update(
      database.prayerLogs,
    )..where((table) => table.id.equals(prayer.id))).write(
      PrayerLogsCompanion(
        fardStatus: Value(FardStatus.prayed.value),
        updatedAt: Value(now),
      ),
    );
    await (database.update(
      database.dailyAmalLogs,
    )..where((table) => table.id.equals(amal.id))).write(
      DailyAmalLogsCompanion(
        isCompleted: const Value(true),
        updatedAt: Value(now),
      ),
    );
    await (database.update(
      database.dhikrLogs,
    )..where((table) => table.id.equals(dhikr.id))).write(
      DhikrLogsCompanion(
        completedCount: const Value(33),
        updatedAt: Value(now),
      ),
    );

    expect(
      (await database.select(database.prayerLogs).getSingle()).fardStatus,
      FardStatus.prayed.value,
    );
    expect(
      (await database.select(database.dailyAmalLogs).getSingle()).isCompleted,
      isTrue,
    );
    expect(
      (await database.select(database.dhikrLogs).getSingle()).completedCount,
      33,
    );
  });

  test('Test A: migrates full schema 25 database safely', () async {
    await database.close();
    database = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (sqliteDatabase) {
          sqliteDatabase.execute('PRAGMA foreign_keys = ON');
          sqliteDatabase.execute('PRAGMA user_version = 25');
          sqliteDatabase.execute('''
            CREATE TABLE dua_categories (
              id TEXT NOT NULL PRIMARY KEY,
              name_en TEXT NOT NULL,
              name_bn TEXT,
              description_en TEXT,
              description_bn TEXT,
              icon_key TEXT NOT NULL,
              color_token TEXT NOT NULL,
              sort_order INTEGER NOT NULL,
              is_default INTEGER NOT NULL DEFAULT 1,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
          sqliteDatabase.execute('''
            CREATE TABLE dua_entries (
              id TEXT NOT NULL PRIMARY KEY,
              category_id TEXT NOT NULL,
              title TEXT NOT NULL,
              arabic_text TEXT NOT NULL,
              transliteration TEXT NOT NULL,
              english_meaning TEXT NOT NULL,
              bangla_meaning TEXT NOT NULL,
              source_reference TEXT NOT NULL,
              benefit_note TEXT,
              sort_order INTEGER NOT NULL,
              is_default INTEGER NOT NULL DEFAULT 1,
              metadata_json TEXT,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL,
              FOREIGN KEY (category_id) REFERENCES dua_categories (id) ON DELETE CASCADE
            )
          ''');
          sqliteDatabase.execute('''
            INSERT INTO dua_categories (id, name_en, icon_key, color_token, sort_order, created_at, updated_at) 
            VALUES ('dua_category_masnun_প্রতিদিনের', 'Old Daily Duas', 'today', 'dua', 1, 100, 100)
          ''');
          sqliteDatabase.execute('''
            INSERT INTO dua_entries (id, category_id, title, arabic_text, transliteration, english_meaning, bangla_meaning, source_reference, sort_order, is_default, created_at, updated_at)
            VALUES ('test_dua_1', 'dua_category_masnun_প্রতিদিনের', 'Title', 'Ar', 'Tr', 'En', 'Bn', 'Ref', 1, 1, 100, 100)
          ''');
        },
      ),
    );

    final categories = await database.select(database.duaCategories).get();
    final entries = await database.select(database.duaEntries).get();

    expect(categories.any((c) => c.id == 'dua_category_masnun_daily'), isTrue);
    expect(
      categories.any((c) => c.id == 'dua_category_masnun_প্রতিদিনের'),
      isFalse,
    );
    expect(entries.first.categoryId, 'dua_category_masnun_daily');
    expect(entries.length, 1);
  });

  test(
    'Test B: migration completes successfully on categories-only schema',
    () async {
      await database.close();
      database = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (sqliteDatabase) {
            sqliteDatabase.execute('PRAGMA user_version = 25');
            sqliteDatabase.execute('''
            CREATE TABLE dua_categories (
              id TEXT NOT NULL PRIMARY KEY,
              name_en TEXT NOT NULL,
              name_bn TEXT,
              description_en TEXT,
              description_bn TEXT,
              icon_key TEXT NOT NULL,
              color_token TEXT NOT NULL,
              sort_order INTEGER NOT NULL,
              is_default INTEGER NOT NULL DEFAULT 1,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
            sqliteDatabase.execute('''
            INSERT INTO dua_categories (id, name_en, icon_key, color_token, sort_order, created_at, updated_at) 
            VALUES ('dua_category_masnun_প্রতিদিনের', 'Old Daily Duas', 'today', 'dua', 1, 100, 100)
          ''');
          },
        ),
      );

      // This should not throw.
      final categories = await database.select(database.duaCategories).get();
      expect(
        categories.any((c) => c.id == 'dua_category_masnun_daily'),
        isTrue,
        reason: 'Canonical category is safely inserted',
      );
      expect(
        categories.any((c) => c.id == 'dua_category_masnun_প্রতিদিনের'),
        isFalse,
        reason: 'Legacy category is safely removed',
      );
    },
  );

  test(
    'Test C: migration completes successfully on entries-only schema',
    () async {
      await database.close();
      database = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (sqliteDatabase) {
            sqliteDatabase.execute('PRAGMA user_version = 25');
            sqliteDatabase.execute('''
            CREATE TABLE dua_entries (
              id TEXT NOT NULL PRIMARY KEY,
              category_id TEXT NOT NULL,
              title TEXT NOT NULL,
              arabic_text TEXT NOT NULL,
              transliteration TEXT NOT NULL,
              english_meaning TEXT NOT NULL,
              bangla_meaning TEXT NOT NULL,
              source_reference TEXT NOT NULL,
              benefit_note TEXT,
              sort_order INTEGER NOT NULL,
              is_default INTEGER NOT NULL DEFAULT 1,
              metadata_json TEXT,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
            sqliteDatabase.execute('''
            INSERT INTO dua_entries (id, category_id, title, arabic_text, transliteration, english_meaning, bangla_meaning, source_reference, sort_order, is_default, created_at, updated_at)
            VALUES ('test_dua_1', 'dua_category_masnun_প্রতিদিনের', 'Title', 'Ar', 'Tr', 'En', 'Bn', 'Ref', 1, 1, 100, 100)
          ''');
          },
        ),
      );

      // This should not throw.
      final entries = await database.select(database.duaEntries).get();
      expect(
        entries.first.categoryId,
        'dua_category_masnun_প্রতিদিনের',
        reason:
            'Category ID remains unchanged because categories table is absent',
      );
    },
  );

  test(
    'Test D: migration completes without throwing when neither table exists',
    () async {
      await database.close();
      database = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (sqliteDatabase) {
            sqliteDatabase.execute('PRAGMA user_version = 25');
            // No tables created
          },
        ),
      );

      // This should not throw.
      final version = await database
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.read<int>('user_version'), 30);
    },
  );

  test(
    'Test E: migration completes correctly on a partially completed migration',
    () async {
      await database.close();
      database = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (sqliteDatabase) {
            sqliteDatabase.execute('PRAGMA foreign_keys = ON');
            sqliteDatabase.execute('PRAGMA user_version = 25');
            sqliteDatabase.execute('''
            CREATE TABLE dua_categories (
              id TEXT NOT NULL PRIMARY KEY,
              name_en TEXT NOT NULL,
              name_bn TEXT,
              description_en TEXT,
              description_bn TEXT,
              icon_key TEXT NOT NULL,
              color_token TEXT NOT NULL,
              sort_order INTEGER NOT NULL,
              is_default INTEGER NOT NULL DEFAULT 1,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
            sqliteDatabase.execute('''
            CREATE TABLE dua_entries (
              id TEXT NOT NULL PRIMARY KEY,
              category_id TEXT NOT NULL,
              title TEXT NOT NULL,
              arabic_text TEXT NOT NULL,
              transliteration TEXT NOT NULL,
              english_meaning TEXT NOT NULL,
              bangla_meaning TEXT NOT NULL,
              source_reference TEXT NOT NULL,
              benefit_note TEXT,
              sort_order INTEGER NOT NULL,
              is_default INTEGER NOT NULL DEFAULT 1,
              metadata_json TEXT,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL,
              FOREIGN KEY (category_id) REFERENCES dua_categories (id) ON DELETE CASCADE
            )
          ''');

            // Legacy and canonical categories both exist
            sqliteDatabase.execute('''
            INSERT INTO dua_categories (id, name_en, icon_key, color_token, sort_order, created_at, updated_at) 
            VALUES ('dua_category_masnun_প্রতিদিনের', 'Old Daily Duas', 'today', 'dua', 1, 100, 100)
          ''');
            sqliteDatabase.execute('''
            INSERT INTO dua_categories (id, name_en, icon_key, color_token, sort_order, created_at, updated_at) 
            VALUES ('dua_category_masnun_daily', 'Daily Duas', 'today', 'dua', 1, 100, 100)
          ''');

            // Some entries already use canonical, some still use legacy
            sqliteDatabase.execute('''
            INSERT INTO dua_entries (id, category_id, title, arabic_text, transliteration, english_meaning, bangla_meaning, source_reference, sort_order, is_default, created_at, updated_at)
            VALUES ('test_dua_1', 'dua_category_masnun_প্রতিদিনের', 'Title', 'Ar', 'Tr', 'En', 'Bn', 'Ref', 1, 1, 100, 100)
          ''');
            sqliteDatabase.execute('''
            INSERT INTO dua_entries (id, category_id, title, arabic_text, transliteration, english_meaning, bangla_meaning, source_reference, sort_order, is_default, created_at, updated_at)
            VALUES ('test_dua_2', 'dua_category_masnun_daily', 'Title2', 'Ar', 'Tr', 'En', 'Bn', 'Ref', 2, 1, 100, 100)
          ''');
          },
        ),
      );

      final categories = await database.select(database.duaCategories).get();
      final entries = await database.select(database.duaEntries).get();

      expect(
        categories.any((c) => c.id == 'dua_category_masnun_daily'),
        isTrue,
      );
      expect(
        categories.any((c) => c.id == 'dua_category_masnun_প্রতিদিনের'),
        isFalse,
      );
      expect(
        entries.every((e) => e.categoryId == 'dua_category_masnun_daily'),
        isTrue,
      );
      expect(entries.length, 2);
    },
  );
}

Future<List<QueryRow>> _intelligenceTables(AppDatabase database) {
  return database.customSelect('''
    SELECT name
    FROM sqlite_master
    WHERE type = 'table'
      AND name IN (
        'tracker_action_events',
        'home_recommendation_events',
        'habit_insight_cache',
        'smart_reminder_events'
      )
  ''').get();
}

Future<List<QueryRow>> _intelligenceIndexes(AppDatabase database) {
  return database.customSelect('''
    SELECT name
    FROM sqlite_master
    WHERE type = 'index'
      AND name IN (
        'idx_tracker_action_events_action_date',
        'idx_tracker_action_events_action_at',
        'idx_tracker_action_events_item',
        'idx_tracker_action_events_item_action_at',
        'idx_tracker_action_events_action_type',
        'idx_tracker_action_events_related_prayer',
        'idx_tracker_action_events_routine_slot',
        'idx_tracker_action_events_source',
        'idx_tracker_action_events_user_id',
        'idx_home_recommendation_events_shown_date',
        'idx_home_recommendation_events_shown_at',
        'idx_home_recommendation_events_recommendation_type',
        'idx_home_recommendation_events_reason_code',
        'idx_home_recommendation_events_target',
        'idx_home_recommendation_events_tapped_at',
        'idx_home_recommendation_events_completed_after_at',
        'idx_home_recommendation_events_user_id',
        'idx_habit_insight_cache_calculated_for_date',
        'idx_habit_insight_cache_insight_type',
        'idx_habit_insight_cache_target',
        'idx_habit_insight_cache_window',
        'idx_habit_insight_cache_related_prayer',
        'idx_habit_insight_cache_routine_slot',
        'idx_habit_insight_cache_expires_at',
        'idx_habit_insight_cache_user_id',
        'idx_smart_reminder_events_scheduled_for',
        'idx_smart_reminder_events_fired_at',
        'idx_smart_reminder_events_target',
        'idx_smart_reminder_events_reminder_type',
        'idx_smart_reminder_events_action_taken',
        'idx_smart_reminder_events_related_prayer',
        'idx_smart_reminder_events_routine_slot',
        'idx_smart_reminder_events_completed_after_at',
        'idx_smart_reminder_events_user_id'
      )
  ''').get();
}
