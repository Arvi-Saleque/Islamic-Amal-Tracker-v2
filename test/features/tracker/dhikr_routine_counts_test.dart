import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Dhikr counts per routine time (routine review #1, #2, #3, #11,
/// 2026-11-18).
void main() {
  late AppDatabase database;
  late TrackerRepository repository;
  final fajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);
  final maghrib = RoutineTimeKey.builtin(RoutineSlot.afterMaghrib);
  final today = DateTime.now();

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(database: database);
    await database.seedInitialData();
  });

  tearDown(() => database.close());

  /// A dhikr with a day target of [dayTarget] and the given per-time
  /// targets.
  Future<String> dhikr({
    int dayTarget = 33,
    Map<String, int> slotTargets = const {},
  }) async {
    final category = (await repository.getCategories(
      TrackerSection.dhikr,
    )).first;
    return repository.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: category.id,
      title: 'SubhanAllah',
      trackerType: TrackerType.counter,
      targetValue: dayTarget.toDouble(),
      iconKey: 'checklist',
      colorToken: 'dhikr',
      metadataJson: slotTargets.isEmpty
          ? null
          : jsonEncode({'slot_targets': slotTargets}),
    );
  }

  Future<DhikrLogCounts> counts(String id) async {
    final log = await (database.select(
      database.dhikrLogs,
    )..where((row) => row.trackerItemId.equals(id))).getSingleOrNull();
    return DhikrLogCounts.of(log);
  }

  Future<void> add(
    String id,
    int amount, {
    RoutineTimeKey? slot,
    bool limitToSlot = true,
  }) => repository.addDhikrCount(
    trackerItemId: id,
    date: today,
    amount: amount,
    targetCount: 33,
    routineSlot: slot,
    limitToSlot: limitToSlot,
  );

  test(
    '#2: a time with its own target counts to it, past the day target',
    () async {
      final id = await dhikr(slotTargets: {fajr.value: 33, maghrib.value: 33});
      await add(id, 33, slot: fajr);
      await add(id, 10, slot: maghrib);

      final after = await counts(id);
      expect(after.completedCount, 43);
      expect(after.sessionCounts, {fajr.value: 33, maghrib.value: 10});
    },
  );

  test("#11: a time's count never passes its target", () async {
    final id = await dhikr(slotTargets: {fajr.value: 33});
    await add(id, 32, slot: fajr);
    // Two quick taps that both saw 32.
    await add(id, 1, slot: fajr);
    await add(id, 1, slot: fajr);
    await add(id, 5, slot: fajr);

    final after = await counts(id);
    expect(after.sessionCounts[fajr.value], 33);
    expect(after.completedCount, 33);
  });

  test(
    'counts for the whole day and for a time never pass the day (18/17)',
    () async {
      // The video of 2026-11-24: 17 a day, Fajr and Maghrib 7 each.
      final id = await dhikr(
        dayTarget: 17,
        slotTargets: {fajr.value: 7, maghrib.value: 7},
      );
      Future<void> add17(int amount, {RoutineTimeKey? slot}) =>
          repository.addDhikrCount(
            trackerItemId: id,
            date: today,
            amount: amount,
            targetCount: 17,
            routineSlot: slot,
          );
      await add17(7, slot: fajr);
      // "+" on the card in the all-dhikr list counts for the whole day.
      await add17(10);
      // Maghrib still has room of its own, but the day is full: the day
      // never passes 17, and Maghrib takes 7 of the 10 counted for the day
      // alone (2026-12-07: Maghrib stayed 0/7 forever before).
      await add17(7, slot: maghrib);

      final after = await counts(id);
      expect(after.completedCount, 17);
      expect(after.sessionCounts, {fajr.value: 7, maghrib.value: 7});
    },
  );

  group('Durood/Istighfar reminders (2026-11-24)', () {
    Future<void> recited(String id, int amount, {int target = 33}) =>
        repository.addDhikrCount(
          trackerItemId: id,
          date: today,
          amount: amount,
          targetCount: target,
          fromReminder: true,
        );

    test('"Recited" is never cut and is kept in its own count', () async {
      final id = await dhikr();
      await add(id, 30);
      await recited(id, 15);
      await recited(id, 15);

      final after = await counts(id);
      expect(after.completedCount, 60);
      expect(after.sessionCounts, {dhikrReminderBucketKey: 30});
    });

    test('more "Recited" than planned does not close a routine time', () async {
      final category = (await repository.getCategories(
        TrackerSection.dhikr,
      )).first;
      final id = await repository.createTrackerItem(
        section: TrackerSection.dhikr,
        categoryId: category.id,
        title: 'Durood',
        trackerType: TrackerType.counter,
        targetValue: 22,
        iconKey: 'checklist',
        colorToken: 'dhikr',
        metadataJson: jsonEncode({
          'slot_targets': {fajr.value: 7},
          dhikrReminderTargetKey: 15,
        }),
      );
      await recited(id, 30, target: 22);
      await repository.addDhikrCount(
        trackerItemId: id,
        date: today,
        amount: 7,
        targetCount: 22,
        routineSlot: fajr,
      );

      final after = await counts(id);
      expect(after.completedCount, 37);
      expect(after.sessionCounts, {dhikrReminderBucketKey: 30, fajr.value: 7});
    });

    Future<TrackerItem> itemOf(String id) => (database.select(
      database.trackerItems,
    )..where((row) => row.id.equals(id))).getSingle();

    test('the day target follows the reminders; a larger own one stays', () async {
      final id = await dhikr(dayTarget: 100);
      await repository.applyDhikrReminderTarget(id, 255);
      var item = await itemOf(id);
      expect(item.targetValue, 255);
      expect(dhikrReminderTargetOf(item), 255);

      // Fewer reminders: lower target (the app's 100 was never the user's).
      await repository.applyDhikrReminderTarget(id, 40);
      expect((await itemOf(id)).targetValue, 40);

      // The user typed 1000: it stays while larger.
      await (database.update(database.trackerItems)
            ..where((row) => row.id.equals(id)))
          .write(
            TrackerItemsCompanion(
              metadataJson: Value(
                jsonEncode({
                  dhikrReminderTargetKey: 40,
                  dhikrUserDayTargetKey: 1000,
                }),
              ),
            ),
          );
      await repository.applyDhikrReminderTarget(id, 255);
      expect((await itemOf(id)).targetValue, 1000);

      // Reminders off: back to the user's own target.
      await repository.applyDhikrReminderTarget(id, 0);
      item = await itemOf(id);
      expect(item.targetValue, 1000);
      expect(dhikrReminderTargetOf(item), 0);
    });

    test('a dhikr the reminders never set is left alone when off', () async {
      final id = await dhikr(dayTarget: 100);
      await repository.applyDhikrReminderTarget(id, 0);
      final item = await itemOf(id);
      expect(item.targetValue, 100);
      expect(item.metadataJson, isNull);
    });

    test('with routine times the reminders add on top', () async {
      final id = await dhikr(
        dayTarget: 33,
        slotTargets: {fajr.value: 33},
      );
      await repository.setItemTimeKeys(trackerItemId: id, keys: [fajr]);
      await repository.applyDhikrReminderTarget(id, 255);
      expect((await itemOf(id)).targetValue, 288);
    });
  });

  test('dhikrDayCountLimit is the larger of the day and its times', () async {
    final id = await dhikr(
      dayTarget: 17,
      slotTargets: {fajr.value: 7, maghrib.value: 7},
    );
    final item = await (database.select(
      database.trackerItems,
    )..where((row) => row.id.equals(id))).getSingle();
    expect(dhikrDayCountLimit(item, 17), 17);
    expect(dhikrDayCountLimit(item, 10), 14);
    expect(dhikrDayCountLimit(null, 17), 17);
  });

  test('without a time target the day target caps, as before', () async {
    final id = await dhikr();
    await add(id, 30, slot: fajr);
    await add(id, 10, slot: maghrib);

    final after = await counts(id);
    expect(after.completedCount, 33);
    expect(after.sessionCounts, {fajr.value: 30, maghrib.value: 3});
  });

  test(
    '#1: "−" on the day count takes from the day, not only the time',
    () async {
      final id = await dhikr();
      // 20 from the dhikr page, 5 in the fajr session.
      await add(id, 20);
      await add(id, 5, slot: fajr);

      // The session shows the day's count (no time target): −8.
      await add(id, -8, slot: fajr, limitToSlot: false);
      var after = await counts(id);
      expect(after.completedCount, 17);
      expect(after.sessionCounts, isEmpty);

      // Limited to the time (a time with its own target): nothing left there.
      await add(id, -3, slot: fajr);
      after = await counts(id);
      expect(after.completedCount, 17);
    },
  );

  test("#1: reset of a time's own count takes it off the day", () async {
    final id = await dhikr(slotTargets: {fajr.value: 33, maghrib.value: 33});
    await add(id, 33, slot: fajr);
    await add(id, 20, slot: maghrib);

    await repository.setDhikrSlotCount(
      trackerItemId: id,
      date: today,
      routineSlot: maghrib,
      count: 0,
      targetCount: 33,
    );

    final after = await counts(id);
    expect(after.completedCount, 33);
    expect(after.sessionCounts, {fajr.value: 33});
  });

  test('#3: undo of a reset puts back the day and every time', () async {
    final id = await dhikr(slotTargets: {fajr.value: 33});
    await add(id, 7);
    // The day (33) is the limit, so the day takes 26 more (2026-11-24: a
    // time's count no longer goes past the day, 40/33 before), and Fajr
    // takes the 7 counted for the day alone too (2026-12-07).
    await add(id, 33, slot: fajr);
    final before = await counts(id);
    expect(before.completedCount, 33);
    expect(before.sessionCounts, {fajr.value: 33});

    // The dhikr page's reset clears the times' counts too.
    await repository.setDhikrCount(
      trackerItemId: id,
      date: today,
      completedCount: 0,
      targetCount: 33,
    );
    expect((await counts(id)).sessionCounts, isEmpty);

    await repository.restoreDhikrLog(
      trackerItemId: id,
      date: today,
      counts: before,
      targetCount: 33,
    );
    final after = await counts(id);
    expect(after.completedCount, 33);
    expect(after.sessionCounts, {fajr.value: 33});
  });

  test('setting a time count makes the log when there is none', () async {
    final id = await dhikr(slotTargets: {fajr.value: 33});
    await repository.setDhikrSlotCount(
      trackerItemId: id,
      date: today,
      routineSlot: fajr,
      count: 12,
      targetCount: 33,
    );
    final after = await counts(id);
    expect(after.completedCount, 12);
    expect(after.sessionCounts, {fajr.value: 12});
  });

  test('dhikrRoutineSlotTarget reads slot_targets', () async {
    final id = await dhikr(slotTargets: {fajr.value: 11});
    final item = await (database.select(
      database.trackerItems,
    )..where((row) => row.id.equals(id))).getSingle();
    expect(dhikrRoutineSlotTarget(item, fajr), 11);
    expect(dhikrRoutineSlotTarget(item, maghrib), 0);
    expect(dhikrRoutineSlotTarget(null, fajr), 0);
  });
}
