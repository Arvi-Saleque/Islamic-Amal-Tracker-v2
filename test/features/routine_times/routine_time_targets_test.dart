import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/presentation/routine_time_targets.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

const _ownId = '3f2a9c1e-5b7d-4e8a-9c21-7d4e5f6a8b90';

void main() {
  late AppDatabase database;
  late TrackerRepository tracker;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    tracker = buildTestTrackerRepository(database: database);
    await database.seedInitialData();
  });

  tearDown(() => database.close());

  Future<TrackerItem> dhikr({
    required String? routineSlot,
    Map<String, double>? targets,
    double? sessionTarget,
  }) async {
    final category = (await tracker.getCategories(TrackerSection.dhikr)).first;
    final id = await tracker.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: category.id,
      title: 'Tasbih',
      trackerType: TrackerType.counter,
      sessionTarget: sessionTarget,
      iconKey: 'repeat',
      colorToken: 'dhikr',
      metadataJson: targets == null
          ? null
          : jsonEncode({'slot_targets': targets}),
    );
    await tracker.updateRoutineSlot(id, routineSlot);
    return (database.select(
      database.trackerItems,
    )..where((row) => row.id.equals(id))).getSingle();
  }

  double? parse(String text) => double.tryParse(text);

  test('times and targets: shown ones edited, others kept', () async {
    final item = await dhikr(
      routineSlot: 'after_fajr,time:$_ownId,time:newer',
      targets: {'after_fajr': 33, 'time:$_ownId': 10, 'time:newer': 7},
    );
    final controller = RoutineTimeTargetsController(
      item: item,
      format: (value) => value.round().toString(),
    );
    addTearDown(controller.dispose);
    final fajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);
    final own = RoutineTimeKey.custom(_ownId);
    final isha = RoutineTimeKey.builtin(RoutineSlot.afterIsha);

    expect(controller.fieldFor(fajr).text, '33');
    expect(controller.fieldFor(own).text, '10');

    controller.toggle(fajr);
    controller.toggle(isha);
    controller.fieldFor(own).text = '20';
    controller.fieldFor(isha).text = '';

    expect(controller.keys.map((key) => key.value), [
      'time:$_ownId',
      'time:newer',
      'after_isha',
    ]);
    expect(controller.targets(parse), {'time:$_ownId': 20, 'time:newer': 7});
  });

  test(
    'the old single target fills every time until per-time ones exist',
    () async {
      final item = await dhikr(
        routineSlot: 'after_fajr,after_isha',
        sessionTarget: 100,
      );
      final controller = RoutineTimeTargetsController(
        item: item,
        format: (value) => value.round().toString(),
      );
      addTearDown(controller.dispose);
      expect(
        controller.fieldFor(RoutineTimeKey.builtin(RoutineSlot.afterIsha)).text,
        '100',
      );
    },
  );

  test('a new item starts with no times', () {
    final controller = RoutineTimeTargetsController(
      item: null,
      format: (value) => '$value',
    );
    addTearDown(controller.dispose);
    expect(controller.keys, isEmpty);
    expect(controller.targets(parse), isEmpty);
  });
}
