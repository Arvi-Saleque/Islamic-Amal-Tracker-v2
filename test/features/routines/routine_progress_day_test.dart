import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/models/routine_item_progress.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/providers/routine_progress_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// A time carried over past midnight shows the day before's marks (routine
/// review #7, 2026-11-18: the day starts at Fajr).
void main() {
  late AppDatabase database;
  late TrackerRepository repository;
  late ProviderContainer container;
  final sleep = RoutineTimeKey.builtin(RoutineSlot.beforeSleep);
  final today = DateTime(2026, 11, 18);
  final yesterday = DateTime(2026, 11, 17);

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(database: database);
    await database.seedInitialData();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        trackerRepositoryProvider.overrideWithValue(repository),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  Future<Map<RoutineTimeKey, RoutineSlotSummary>> progressOn(
    DateTime day,
  ) async {
    final sub = container.listen(
      routineProgressForDayProvider(day),
      (_, _) {},
    );
    for (var i = 0; i < 200 && !sub.read().hasValue; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    return sub.read().requireValue;
  }

  test('each day shows its own marks', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final id = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Sleep dua',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    await repository.setItemTimeKeys(trackerItemId: id, keys: [sleep]);
    // Read at 00:30: it belongs to last night.
    await repository.setDailyAmalCompletion(
      trackerItemId: id,
      date: yesterday,
      isCompleted: true,
    );

    bool doneOn(Map<RoutineTimeKey, RoutineSlotSummary> map) =>
        map[sleep]!.items.singleWhere((e) => e.item.id == id).isComplete;
    expect(doneOn(await progressOn(yesterday)), isTrue);
    expect(doneOn(await progressOn(today)), isFalse);
  });
}
