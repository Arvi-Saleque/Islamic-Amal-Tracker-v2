import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/smart_routine_slot_matcher.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../helpers/prayer_repository_test_factory.dart';
import '../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  test('P7: the sunnah of an excused prayer is not marked missed', () async {
    final prayers = buildTestPrayerRepository(database: database);
    final date = DateTime(2026, 5, 16);
    await prayers.ensurePrayerLogsForDate(date);
    final dhuhr = (await prayers.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.dhuhr.value);
    await prayers.updateFardStatus(
      prayerLogId: dhuhr.id,
      fardStatus: FardStatus.excused,
    );

    await prayers.markElapsedPendingPrayerPartsMissed(
      date: date,
      times: DailyPrayerTimes(
        date: date,
        fajr: const TimeOfDay(hour: 5, minute: 0),
        sunrise: const TimeOfDay(hour: 6, minute: 0),
        dhuhr: const TimeOfDay(hour: 12, minute: 0),
        asr: const TimeOfDay(hour: 15, minute: 0),
        maghrib: const TimeOfDay(hour: 18, minute: 0),
        isha: const TimeOfDay(hour: 20, minute: 0),
        timezone: 'Asia/Dhaka',
        methodName: 'Test',
      ),
      now: DateTime(2026, 5, 16, 16),
    );

    final after = (await prayers.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.id == dhuhr.id);
    expect(after.fardStatus, FardStatus.excused.value);
    expect(after.sunnahBeforeStatus, isNot(SunnahStatus.missed.value));
    expect(after.sunnahAfterStatus, isNot(SunnahStatus.missed.value));
  });

  test(
    'A9: a new item goes after the last one, also after an archive',
    () async {
      final tracker = buildTestTrackerRepository(database: database);
      final category = (await tracker.getCategories(
        TrackerSection.dailyAmal,
      )).first;
      Future<String> add(String title) => tracker.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: title,
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      final first = await add('First');
      await add('Second');
      await tracker.archiveTrackerItem(first);
      await add('Third');

      final orders = (await tracker.getItems(
        TrackerSection.dailyAmal,
      )).map((item) => item.sortOrder).toList();
      expect(orders.toSet(), hasLength(orders.length));
    },
  );

  test('D9: counting on a deleted dhikr log brings it back', () async {
    final tracker = buildTestTrackerRepository(database: database);
    final category = (await tracker.getCategories(TrackerSection.dhikr)).first;
    final itemId = await tracker.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: category.id,
      title: 'Subhanallah',
      trackerType: TrackerType.counter,
      targetValue: 33,
      unit: 'count',
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );
    final today = DateTime.now();
    await tracker.addDhikrCount(trackerItemId: itemId, date: today, amount: 5);
    await database
        .update(database.dhikrLogs)
        .write(DhikrLogsCompanion(deletedAt: Value(DateTime.now().toUtc())));

    await tracker.addDhikrCount(trackerItemId: itemId, date: today, amount: 1);

    final log = await database.select(database.dhikrLogs).getSingle();
    expect(log.deletedAt, isNull);
  });

  group('H8: routine suggestions by name', () {
    HomeAmalItem item(String name) => HomeAmalItem(
      id: name,
      name: name,
      isDone: false,
      trackerType: TrackerType.boolean,
    );

    test('short keywords match whole words only', () {
      expect(
        SmartRoutineSlotMatcher.doesAmalMatchSlot(
          item('Salam to parents'),
          SmartRoutineSlot.afterFajr,
        ),
        isFalse,
      );
      expect(
        SmartRoutineSlotMatcher.doesAmalMatchSlot(
          item('Morning adhkar'),
          SmartRoutineSlot.afterFajr,
        ),
        isTrue,
      );
      expect(
        SmartRoutineSlotMatcher.doesAmalMatchSlot(
          item('Dhuhr sunnah'),
          SmartRoutineSlot.afterDhuhr,
        ),
        isTrue,
      );
    });
  });
}
