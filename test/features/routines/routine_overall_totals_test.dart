import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/models/routine_item_progress.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/widgets/routine_helpers.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  Future<TrackerItem> createItem(
    TrackerSection section,
    TrackerType type, {
    double? sessionTarget,
  }) async {
    final tracker = buildTestTrackerRepository(database: database);
    final category = (await tracker.getCategories(section)).first;
    final id = await tracker.createTrackerItem(
      section: section,
      categoryId: category.id,
      title: 'A5 ${section.value}',
      trackerType: type,
      sessionTarget: sessionTarget,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    return (database.select(
      database.trackerItems,
    )..where((row) => row.id.equals(id))).getSingle();
  }

  RoutineSlotSummary summary(
    RoutineSlot slot,
    List<(TrackerItem, bool)> items,
  ) {
    return RoutineSlotSummary(
      time: RoutineTimeKey.builtin(slot),
      items: [
        for (final (item, done) in items)
          RoutineItemProgress(
            item: item,
            progress: done ? 1.0 : 0.0,
            isComplete: done,
          ),
      ],
      completedCount: items.where((entry) => entry.$2).length,
      totalCount: items.length,
      progress: 0,
    );
  }

  test('A5: a yes/no amal in two routines counts once overall', () async {
    final amal = await createItem(
      TrackerSection.dailyAmal,
      TrackerType.boolean,
    );

    final ticked = overallRoutineTotals([
      summary(RoutineSlot.afterFajr, [(amal, true)]),
      summary(RoutineSlot.afterIsha, [(amal, true)]),
    ]);
    expect(ticked, (total: 1, completed: 1));

    final open = overallRoutineTotals([
      summary(RoutineSlot.afterFajr, [(amal, false)]),
      summary(RoutineSlot.afterIsha, [(amal, false)]),
    ]);
    expect(open, (total: 1, completed: 0));
  });

  test('A5: a dhikr with a per-routine target counts per routine', () async {
    final dhikr = await createItem(
      TrackerSection.dhikr,
      TrackerType.counter,
      sessionTarget: 33,
    );

    final totals = overallRoutineTotals([
      summary(RoutineSlot.afterFajr, [(dhikr, true)]),
      summary(RoutineSlot.afterIsha, [(dhikr, false)]),
    ]);
    expect(totals, (total: 2, completed: 1));
  });
}
