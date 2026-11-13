import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/models/amal_time_group.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/widgets/time_entries.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// The Dhikr and Reading pages' by-time view: an item in several routine
/// times is listed under each, and a time with its own target counts that
/// time's amount.
void main() {
  late AppDatabase database;
  late TrackerRepository tracker;
  final times = resolveRoutineTimes(const []);
  RoutineTime time(RoutineSlot slot) =>
      times.firstWhere((time) => time.builtin == slot);

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await database.seedInitialData();
    tracker = buildTestTrackerRepository(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<TrackerItem> dhikr(
    String title,
    List<RoutineSlot> slots, {
    Map<String, double> slotTargets = const {},
  }) async {
    final category = (await tracker.getCategories(TrackerSection.dhikr)).first;
    final id = await tracker.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: category.id,
      title: title,
      trackerType: TrackerType.counter,
      targetValue: 33,
      unit: 'count',
      iconKey: 'repeat',
      colorToken: 'dhikr',
      metadataJson: slotTargets.isEmpty
          ? null
          : jsonEncode({'slot_targets': slotTargets}),
    );
    if (slots.isNotEmpty) {
      await tracker.setItemTimeKeys(
        trackerItemId: id,
        keys: [for (final slot in slots) RoutineTimeKey.builtin(slot)],
      );
    }
    return (await tracker.getItems(
      TrackerSection.dhikr,
    )).firstWhere((item) => item.id == id);
  }

  test('times come in day order', () {
    expect(
      [
        for (final time in routineTimesInDayOrder(
          times,
          PrayerMinutes.fallback,
        ))
          time.builtin,
      ],
      [
        for (final group in AmalTimeGroup.prayers) ...group.slots,
      ],
    );
  });

  test('a dhikr in two times is under both; one with none is any time', () async {
    final both = await dhikr('SubhanAllah', [
      RoutineSlot.afterAsr,
      RoutineSlot.afterFajr,
    ]);
    final loose = await dhikr('Durood', const []);

    final sections = itemsByEveryTime(
      [both, loose],
      times,
      PrayerMinutes.fallback,
    );

    expect([for (final s in sections) s.time?.builtin], [
      RoutineSlot.afterFajr,
      RoutineSlot.afterAsr,
      null,
    ]);
    expect(sections[0].items.single.id, both.id);
    expect(sections[1].items.single.id, both.id);
    expect(sections[2].items.single.id, loose.id);
    expect(sections[2].key, 'anytime');
  });

  test('a time with its own target counts that time only', () async {
    final item = await dhikr(
      'SubhanAllah',
      [RoutineSlot.afterFajr, RoutineSlot.afterAsr],
      slotTargets: {RoutineSlot.afterAsr.value: 10},
    );
    final today = DateTime.now();
    await tracker.addDhikrCount(
      trackerItemId: item.id,
      date: today,
      amount: 10,
      routineSlot: RoutineTimeKey.builtin(RoutineSlot.afterAsr),
    );
    final log = await database.select(database.dhikrLogs).getSingle();
    final asr = time(RoutineSlot.afterAsr);
    final fajr = time(RoutineSlot.afterFajr);

    expect(ownTimeTarget(item, asr), 10);
    expect(ownTimeTarget(item, fajr), isNull);
    expect(sessionAmount(log.sessionCountsJson, asr), 10);
    expect(dhikrTimeProgress(item, log, asr), 1);
    // No target of its own after Fajr: the day's 10 of 33.
    expect(dhikrTimeProgress(item, log, fajr), closeTo(10 / 33, 1e-9));

    final progress = timeGroupProgress(
      itemsByEveryTime([item], times, PrayerMinutes.fallback),
      PrayerMinutes.fallback,
      (item, time) => dhikrTimeProgress(item, log, time),
    );
    expect(progress[AmalTimeGroup.asr]!.done, 1);
    expect(progress[AmalTimeGroup.asr]!.fraction, 1);
    expect(progress[AmalTimeGroup.fajr]!.done, 0);
    expect(progress[AmalTimeGroup.fajr]!.total, 1);
    expect(progress[AmalTimeGroup.fajr]!.fraction, closeTo(10 / 33, 1e-9));
    expect(progress[AmalTimeGroup.isha]!.total, 0);
  });

  test('a ring fills by its own fraction when one is given', () {
    expect(const AmalGroupProgress(0, 2, fraction: 0.4).fraction, 0.4);
    expect(const AmalGroupProgress(1, 4).fraction, 0.25);
  });
}
