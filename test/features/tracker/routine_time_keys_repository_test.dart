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

const _customId = '3f2a9c1e-5b7d-4e8a-9c21-7d4e5f6a8b90';

void main() {
  late AppDatabase database;
  late TrackerRepository repository;
  final custom = RoutineTimeKey.custom(_customId);
  final fajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);
  final isha = RoutineTimeKey.builtin(RoutineSlot.afterIsha);

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(database: database);
    await database.seedInitialData();
  });

  tearDown(() => database.close());

  Future<TrackerItem> itemById(String id) async =>
      (await database.select(database.trackerItems).get()).singleWhere(
        (item) => item.id == id,
      );

  var duaIndex = 0;
  Future<String> newItem() async {
    final duas = await database.select(database.duaEntries).get();
    final dua = duas[duaIndex++];
    return (await repository.addDuaToRoutine(dua, null)).trackerItemId;
  }

  test('older slot methods never drop a custom time', () async {
    final id = await newItem();
    await repository.setItemTimeKeys(trackerItemId: id, keys: [fajr, custom]);

    await repository.updateTrackerItemRoutineSlots(
      trackerItemId: id,
      slots: const [RoutineSlot.afterIsha],
    );
    expect((await itemById(id)).routineSlot, 'after_isha,time:$_customId');

    await repository.moveTrackerItemRoutineSlot(
      trackerItemId: id,
      from: RoutineSlot.afterIsha,
      to: RoutineSlot.beforeSleep,
    );
    expect((await itemById(id)).routineSlot, 'before_sleep,time:$_customId');

    await repository.removeTrackerItemRoutineSlot(
      trackerItemId: id,
      slot: RoutineSlot.beforeSleep,
    );
    expect((await itemById(id)).routineSlot, 'time:$_customId');
  });

  test('a new time goes last in that time; a left time loses its order and '
      'target', () async {
    final first = await newItem();
    final second = await newItem();
    await repository.addItemToTime(trackerItemId: first, key: custom);
    await repository.addItemToTime(trackerItemId: second, key: custom);

    final byKey = await repository.watchItemsByTimeKey().first;
    expect(byKey[custom]!.map((i) => i.id), [first, second]);

    // A per-time target, as the dhikr sheet stores it.
    final item = await itemById(second);
    final meta = jsonDecode(item.metadataJson!) as Map<String, dynamic>;
    meta['slot_targets'] = {custom.value: 33, isha.value: 100};
    await database
        .update(database.trackerItems)
        .replace(item.copyWith(metadataJson: Value(jsonEncode(meta))));

    await repository.removeItemFromTime(trackerItemId: second, key: custom);
    final after = jsonDecode((await itemById(second)).metadataJson!) as Map;
    expect((after['slot_targets'] as Map).keys, [isha.value]);
    expect(after['slot_sort_orders'], isNull);
  });

  test('deleting a custom time moves its items to any time', () async {
    final onlyCustom = await newItem();
    final both = await newItem();
    await repository.setItemTimeKeys(trackerItemId: onlyCustom, keys: [custom]);
    await repository.setItemTimeKeys(trackerItemId: both, keys: [isha, custom]);

    expect(await repository.removeTimeKeyFromAllItems(custom), 2);
    expect((await itemById(onlyCustom)).routineSlot, isNull);
    expect((await itemById(both)).routineSlot, 'after_isha');
  });

  test(
    'the built-in view skips custom keys, the key view keeps them',
    () async {
      final id = await newItem();
      await repository.setItemTimeKeys(trackerItemId: id, keys: [fajr, custom]);
      final bySlot = await repository.watchItemsByRoutineSlot().first;
      expect(bySlot.keys, [RoutineSlot.afterFajr]);
      final byKey = await repository.watchItemsByTimeKey().first;
      expect(byKey.keys, unorderedEquals([fajr, custom]));
    },
  );
}
