import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/dhikr_per_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// "প্রতিবার" (2026-11-20): a dhikr in routine times counts per time, and
/// the day's target is the sum over its times.
void main() {
  group('dhikrPerTimeTargets', () {
    DhikrPerTimeTargets run(
      List<String> keys, {
      Map<String, dynamic> metadata = const {},
      double? target,
    }) => dhikrPerTimeTargets(
      keys: keys,
      metadata: metadata,
      targetValue: target,
      sessionTarget: null,
    );

    test('an existing dhikr: its target becomes the count of each time', () {
      final result = run(['a', 'b', 'c', 'd', 'e'], target: 33);
      expect(result.targetValue, 165);
      expect(result.sessionTarget, 33);
      expect(result.metadata[dhikrPerTimeKey], 33);
      expect(result.metadata['slot_targets'], {
        'a': 33,
        'b': 33,
        'c': 33,
        'd': 33,
        'e': 33,
      });
    });

    test('a time keeps its own number', () {
      final result = run(
        ['a', 'b'],
        metadata: {
          'slot_targets': {'b': 10},
          'source': 'x',
        },
        target: 33,
      );
      expect(result.targetValue, 43);
      expect(result.metadata['slot_targets'], {'a': 33, 'b': 10});
      expect(result.metadata['source'], 'x');
    });

    test('times that all had the same own number count that', () {
      final result = run(
        ['a', 'b'],
        metadata: {
          'slot_targets': {'a': 33, 'b': 33},
        },
        target: 100,
      );
      expect(result.metadata[dhikrPerTimeKey], 33);
      expect(result.targetValue, 66);
    });

    test('running it again changes nothing', () {
      final once = run(['a', 'b'], target: 33);
      final twice = dhikrPerTimeTargets(
        keys: ['a', 'b'],
        metadata: once.metadata,
        targetValue: once.targetValue,
        sessionTarget: once.sessionTarget,
      );
      expect(twice.targetValue, once.targetValue);
      expect(jsonEncode(twice.metadata), jsonEncode(once.metadata));
    });

    test('out of every time: the per-time count is the day count', () {
      final once = run(['a', 'b'], target: 33);
      final none = dhikrPerTimeTargets(
        keys: const [],
        metadata: once.metadata,
        targetValue: once.targetValue,
        sessionTarget: once.sessionTarget,
      );
      expect(none.targetValue, 33);
      expect(none.sessionTarget, isNull);
      expect(none.metadata.containsKey(dhikrPerTimeKey), isFalse);
      expect(none.metadata.containsKey('slot_targets'), isFalse);
    });

    test('no count at all, or no times: nothing changes', () {
      expect(run(['a']).targetValue, isNull);
      expect(run(['a']).metadata, isEmpty);
      expect(run(const [], target: 33).targetValue, 33);
    });
  });

  group('repository', () {
    late AppDatabase database;
    late TrackerRepository repository;
    final fajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);
    final asr = RoutineTimeKey.builtin(RoutineSlot.afterAsr);
    final isha = RoutineTimeKey.builtin(RoutineSlot.afterIsha);

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      repository = buildTestTrackerRepository(database: database);
      await database.seedInitialData();
    });

    tearDown(() => database.close());

    Future<TrackerItem> itemById(String id) => (database.select(
      database.trackerItems,
    )..where((row) => row.id.equals(id))).getSingle();

    Future<String> dhikr(TrackerSection section) async {
      final category = (await repository.getCategories(section)).first;
      return repository.createTrackerItem(
        section: section,
        categoryId: category.id,
        title: 'SubhanAllah',
        trackerType: section == TrackerSection.dhikr
            ? TrackerType.counter
            : TrackerType.boolean,
        targetValue: 33,
        iconKey: 'repeat',
        colorToken: 'dhikr',
      );
    }

    test('times added or taken away move the day target', () async {
      final id = await dhikr(TrackerSection.dhikr);
      await repository.setItemTimeKeys(
        trackerItemId: id,
        keys: [fajr, asr, isha],
      );
      expect((await itemById(id)).targetValue, 99);

      await repository.removeItemFromTime(trackerItemId: id, key: asr);
      expect((await itemById(id)).targetValue, 66);

      await repository.setItemTimeKeys(trackerItemId: id, keys: const []);
      final item = await itemById(id);
      expect(item.targetValue, 33);
      expect(item.metadataJson, isNull);
    });

    test('only dhikr count per time', () async {
      final id = await dhikr(TrackerSection.dailyAmal);
      await repository.setItemTimeKeys(trackerItemId: id, keys: [fajr, asr]);
      expect((await itemById(id)).targetValue, 33);
    });

    test('an older dhikr in times is put on the rule once', () async {
      final id = await dhikr(TrackerSection.dhikr);
      // As an older build left it: in two times, the day target 33.
      await (database.update(
        database.trackerItems,
      )..where((row) => row.id.equals(id))).write(
        TrackerItemsCompanion(routineSlot: Value('${fajr.value},${asr.value}')),
      );

      expect(await repository.normalizeDhikrPerTimeTargets(), isPositive);
      final item = await itemById(id);
      expect(item.targetValue, 66);
      expect(jsonDecode(item.metadataJson!), {
        dhikrPerTimeKey: 33.0,
        'slot_targets': {fajr.value: 33.0, asr.value: 33.0},
      });

      expect(await repository.normalizeDhikrPerTimeTargets(), 0);
    });
  });
}
