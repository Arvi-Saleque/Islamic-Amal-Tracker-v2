import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/dhikr_session/routine_dhikr_session.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/models/routine_item_progress.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/widgets/routine_helpers.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// The routine's dhikr session (2026-11-14): which dhikr it runs through,
/// where it opens, and which count and target it shows.
void main() {
  late AppDatabase database;
  final afterFajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  Future<TrackerItem> item(
    TrackerSection section,
    String title, {
    double? target,
    Map<String, double>? slotTargets,
  }) async {
    final tracker = buildTestTrackerRepository(database: database);
    final category = (await tracker.getCategories(section)).first;
    final id = await tracker.createTrackerItem(
      section: section,
      categoryId: category.id,
      title: title,
      trackerType: section == TrackerSection.dhikr
          ? TrackerType.counter
          : TrackerType.boolean,
      targetValue: target,
      iconKey: 'repeat',
      colorToken: 'dhikr',
      metadataJson: slotTargets == null
          ? null
          : jsonEncode({'slot_targets': slotTargets}),
    );
    return (database.select(
      database.trackerItems,
    )..where((row) => row.id.equals(id))).getSingle();
  }

  test('runs through the dhikr only, from the first unfinished', () async {
    final amal = RoutineItemProgress(
      item: await item(TrackerSection.dailyAmal, 'Sadaqah'),
      progress: 0,
      isComplete: false,
    );
    final done = RoutineItemProgress(
      item: await item(TrackerSection.dhikr, 'SubhanAllah', target: 33),
      progress: 1,
      isComplete: true,
    );
    final open = RoutineItemProgress(
      item: await item(TrackerSection.dhikr, 'Astaghfirullah', target: 100),
      progress: 0.4,
      isComplete: false,
    );
    final items = [done, amal, open];

    final ids = routineDhikrIds(items);
    expect(ids, [done.item.id, open.item.id]);
    expect(routineDhikrSessionStart(ids, items), 1);
    expect(
      routineDhikrSessionStart(ids, items, startItemId: done.item.id),
      0,
    );
  });

  test('counts to the time\'s own target when it has one', () async {
    final perTime = RoutineItemProgress(
      item: await item(
        TrackerSection.dhikr,
        'Durood',
        target: 100,
        slotTargets: {afterFajr.value: 33},
      ),
      progress: 0.3,
      isComplete: false,
      completedCount: 60,
      targetCount: 100,
      sessionCounts: {afterFajr.value: 10},
    );
    expect(routineDhikrCount(perTime, afterFajr), (current: 10, target: 33));

    final daily = RoutineItemProgress(
      item: await item(TrackerSection.dhikr, 'Tasbih', target: 100),
      progress: 0.6,
      isComplete: false,
      completedCount: 60,
      targetCount: 100,
    );
    expect(routineDhikrCount(daily, afterFajr), (current: 60, target: 100));
    expect(routineDhikrOverallTarget(daily), 100);
  });
}
