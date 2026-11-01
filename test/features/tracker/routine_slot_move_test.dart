import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  group('RoutineSlot list helpers', () {
    test('listFromValue reads every slot once and skips unknown ones', () {
      expect(
        RoutineSlot.listFromValue('after_fajr, after_isha,after_fajr,bogus'),
        [RoutineSlot.afterFajr, RoutineSlot.afterIsha],
      );
      expect(RoutineSlot.listFromValue(null), isEmpty);
      expect(RoutineSlot.listFromValue(''), isEmpty);
      expect(
        RoutineSlot.firstFromValue('after_isha,after_fajr'),
        RoutineSlot.afterIsha,
      );
      // The old single-value parser returns null for a multi-slot value.
      expect(RoutineSlot.fromValue('after_fajr,after_isha'), isNull);
    });

    test('replaceInList moves only the shown slot', () {
      const current = [RoutineSlot.afterFajr, RoutineSlot.afterIsha];
      expect(
        RoutineSlot.replaceInList(
          current,
          from: RoutineSlot.afterFajr,
          to: RoutineSlot.beforeSleep,
        ),
        [RoutineSlot.beforeSleep, RoutineSlot.afterIsha],
      );
      // Moving onto a slot the item is already in just drops the old one.
      expect(
        RoutineSlot.replaceInList(
          current,
          from: RoutineSlot.afterFajr,
          to: RoutineSlot.afterIsha,
        ),
        [RoutineSlot.afterIsha],
      );
      expect(
        RoutineSlot.replaceInList(
          const [],
          from: null,
          to: RoutineSlot.afterFajr,
        ),
        [RoutineSlot.afterFajr],
      );
      expect(
        RoutineSlot.replaceInList(
          current,
          from: RoutineSlot.afterFajr,
          to: RoutineSlot.afterFajr,
        ),
        current,
      );
      // "Not in a routine" removes the item from every routine.
      expect(
        RoutineSlot.replaceInList(
          current,
          from: RoutineSlot.afterFajr,
          to: null,
        ),
        isEmpty,
      );
    });
  });

  group('editing tracker items', () {
    late AppDatabase database;
    late TrackerRepository repository;

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      repository = buildTestTrackerRepository(database: database);
      await database.seedInitialData();
    });

    tearDown(() async {
      await database.close();
    });

    Future<TrackerItem> itemById(String id) async =>
        (await database.select(database.trackerItems).get()).singleWhere(
          (item) => item.id == id,
        );

    test('moving one routine keeps the other routines of the item', () async {
      final dua = (await database.select(database.duaEntries).get()).first;
      final created = await repository.addDuaToRoutine(
        dua,
        RoutineTimeKey.builtin(RoutineSlot.afterFajr),
      );
      final id = created.trackerItemId;
      await repository.updateTrackerItemRoutineSlots(
        trackerItemId: id,
        slots: const [RoutineSlot.afterFajr, RoutineSlot.afterIsha],
      );

      await repository.moveTrackerItemRoutineSlot(
        trackerItemId: id,
        from: RoutineSlot.afterFajr,
        to: RoutineSlot.beforeSleep,
      );

      final item = await itemById(id);
      expect(
        RoutineSlot.listFromValue(item.routineSlot),
        unorderedEquals([RoutineSlot.beforeSleep, RoutineSlot.afterIsha]),
      );
    });

    test(
      'an amal edit that passes the item fields keeps the dua link',
      () async {
        final dua = (await database.select(database.duaEntries).get()).first;
        final created = await repository.addDuaToRoutine(dua, null);
        final before = await itemById(created.trackerItemId);

        // What the amal edit sheet sends now: the new title and the item's
        // own values for everything it does not edit.
        await repository.updateTrackerItem(
          trackerItemId: before.id,
          categoryId: before.categoryId,
          title: 'Renamed',
          description: before.description,
          targetValue: before.targetValue,
          sessionTarget: before.sessionTarget,
          unit: before.unit,
          iconKey: before.iconKey,
          colorToken: before.colorToken,
          metadataJson: before.metadataJson,
        );

        final after = await itemById(before.id);
        expect(after.title, 'Renamed');
        expect(after.description, before.description);
        final metadata = jsonDecode(after.metadataJson!) as Map;
        expect(metadata['duaId'], dua.id);

        // Adding the same dua again finds the renamed item.
        final again = await repository.addDuaToRoutine(dua, null);
        expect(again.wasCreated, isFalse);
        expect(again.trackerItemId, before.id);
      },
    );

    test('a dua added again keeps its other routines', () async {
      final dua = (await database.select(database.duaEntries).get()).first;
      final created = await repository.addDuaToRoutine(
        dua,
        RoutineTimeKey.builtin(RoutineSlot.afterFajr),
      );
      await repository.updateTrackerItemRoutineSlots(
        trackerItemId: created.trackerItemId,
        slots: const [RoutineSlot.afterFajr, RoutineSlot.afterIsha],
      );

      await repository.addDuaToRoutine(
        dua,
        RoutineTimeKey.builtin(RoutineSlot.beforeSleep),
      );

      final item = await itemById(created.trackerItemId);
      expect(
        RoutineSlot.listFromValue(item.routineSlot),
        unorderedEquals([RoutineSlot.beforeSleep, RoutineSlot.afterIsha]),
      );
    });

    test('marking a dua done does not take it out of its routines', () async {
      final dua = (await database.select(database.duaEntries).get()).first;
      final created = await repository.addDuaToRoutine(
        dua,
        RoutineTimeKey.builtin(RoutineSlot.afterFajr),
      );

      await repository.addDuaToRoutine(dua, null, updateSlot: false);

      final item = await itemById(created.trackerItemId);
      expect(RoutineSlot.listFromValue(item.routineSlot), [
        RoutineSlot.afterFajr,
      ]);
    });
  });
}
