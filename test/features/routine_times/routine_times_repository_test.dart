import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/data/day_planner_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_times_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late TrackerRepository tracker;
  late DayPlannerRepository planner;
  late RoutineTimesRepository times;
  final fajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    tracker = buildTestTrackerRepository(database: database);
    planner = DayPlannerRepository(
      database,
      deviceIdService: SyncDeviceIdService(
        SyncMetadataDao(database),
        localStore: MemorySyncDeviceIdLocalStore(),
      ),
    );
    times = RoutineTimesRepository(
      database,
      planner: planner,
      tracker: tracker,
    );
    await database.seedInitialData();
  });

  tearDown(() => database.close());

  Future<String?> slotOf(String id) async =>
      (await database.select(database.trackerItems).get())
          .singleWhere((item) => item.id == id)
          .routineSlot;

  var duaIndex = 0;
  Future<String> newItem() async {
    final duas = await database.select(database.duaEntries).get();
    final dua = duas[duaIndex++];
    return (await tracker.addDuaToRoutine(dua, null)).trackerItemId;
  }

  Future<String> newCustomTime() => planner.saveBlock(
    title: 'Math',
    category: 'study',
    start: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 480),
    end: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 540),
    repeat: const PlanRepeat(),
  );

  test('own times are keyed by their remote id', () async {
    final blockId = await newCustomTime();
    final all = await times.watchTimes().first;
    expect(all, hasLength(10));
    expect(all.last.key.value, 'time:$blockId');
    expect(all.last.blockId, blockId);
  });

  test('deleting an own time moves its items, then deletes it', () async {
    final blockId = await newCustomTime();
    final custom = RoutineTimeKey.custom(blockId);
    final only = await newItem();
    final both = await newItem();
    await tracker.setItemTimeKeys(trackerItemId: only, keys: [custom]);
    await tracker.setItemTimeKeys(trackerItemId: both, keys: [fajr, custom]);

    expect(await times.deleteCustomTime(blockId), 2);
    expect(await slotOf(only), isNull, reason: 'now "any time"');
    expect(await slotOf(both), 'after_fajr');
    expect(await times.watchTimes().first, hasLength(9));
    final block = await database.select(database.planBlocks).getSingle();
    expect(block.deletedAt, isNotNull);

    expect(await times.deleteCustomTime(blockId), 0, reason: 'already gone');
  });

  test(
    'adding a built-in time uses its default; removing it keeps the row',
    () async {
      final rowId = await times.pinBuiltin(
        RoutineSlot.afterAsr,
        title: 'After Asr',
      );
      var asr = (await times.watchTimes().first).firstWhere(
        (t) => t.builtin == RoutineSlot.afterAsr,
      );
      final base = builtinRoutineTimeDefaults[RoutineSlot.afterAsr]!;
      expect(asr.pinned, isTrue);
      expect(asr.blockId, rowId);
      expect(asr.start, base.start);
      expect(asr.end, base.end);
      expect(asr.title, isNull);

      await times.pinBuiltin(
        RoutineSlot.afterAsr,
        title: 'After Asr',
        start: const PlanTimePoint(anchor: PlanAnchor.asr, minutes: 40),
      );
      asr = (await times.watchTimes().first).firstWhere(
        (t) => t.builtin == RoutineSlot.afterAsr,
      );
      expect(asr.start.minutes, 40);

      await times.unpinBuiltin(RoutineSlot.afterAsr);
      asr = (await times.watchTimes().first).firstWhere(
        (t) => t.builtin == RoutineSlot.afterAsr,
      );
      expect(asr.pinned, isFalse);
      expect(asr.start, base.start);
      expect(await database.select(database.planBlocks).get(), hasLength(1));

      await expectLater(
        times.deleteCustomTime(rowId),
        throwsA(isA<ArgumentError>()),
      );
    },
  );

  test('a dhikr counted in an own time keeps that time\'s count', () async {
    final blockId = await newCustomTime();
    final key = RoutineTimeKey.custom(blockId);
    final category = (await tracker.getCategories(TrackerSection.dhikr)).first;
    final id = await tracker.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: category.id,
      title: 'Tasbih',
      trackerType: TrackerType.counter,
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );
    await tracker.addItemToTime(trackerItemId: id, key: key);
    await tracker.addDhikrCount(
      trackerItemId: id,
      date: DateTime.now(),
      amount: 5,
      routineSlot: key,
    );
    final log = await database.select(database.dhikrLogs).getSingle();
    expect(jsonDecode(log.sessionCountsJson!), {'time:$blockId': 5});
    expect(await slotOf(id), 'time:$blockId');
  });
}
