import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// A dua may be in several routine times (2026-11-18): the dua book's
/// "add to routine" sets every picked time instead of moving the dua.
void main() {
  late AppDatabase database;
  late TrackerRepository repository;
  final fajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);
  final maghrib = RoutineTimeKey.builtin(RoutineSlot.afterMaghrib);

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(database: database);
    await database.seedInitialData();
  });

  tearDown(() => database.close());

  Future<TrackerItem> itemById(String id) => (database.select(
    database.trackerItems,
  )..where((item) => item.id.equals(id))).getSingle();

  test('one dua in two times, one item', () async {
    final dua = (await database.select(database.duaEntries).get()).first;

    final first = await repository.setDuaRoutineTimes(dua, [fajr]);
    expect(first.wasCreated, isTrue);

    final second = await repository.setDuaRoutineTimes(dua, [fajr, maghrib]);
    expect(second.wasCreated, isFalse);
    expect(second.trackerItemId, first.trackerItemId);
    expect(
      RoutineTimeKey.listFromValue(
        (await itemById(first.trackerItemId)).routineSlot,
      ),
      [fajr, maghrib],
    );

    // Taken out of every time: still in the daily amal list.
    await repository.setDuaRoutineTimes(dua, const []);
    final item = await itemById(first.trackerItemId);
    expect(RoutineTimeKey.listFromValue(item.routineSlot), isEmpty);
    expect(item.isArchived, isFalse);
  });
}
