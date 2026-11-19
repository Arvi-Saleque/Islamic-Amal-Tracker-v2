import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Dragging items in a routine time saves that time's order, and the
/// routine list comes back in it (reviewer's report, 2026-11-13).
void main() {
  late AppDatabase database;
  late TrackerRepository tracker;
  final afterFajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await database.seedInitialData();
    tracker = buildTestTrackerRepository(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  test('a new order in one time is saved and listed', () async {
    final category = (await tracker.getCategories(TrackerSection.dhikr)).first;
    final ids = <String>[];
    for (final title in ['A', 'B', 'C']) {
      final id = await tracker.createTrackerItem(
        section: TrackerSection.dhikr,
        categoryId: category.id,
        title: title,
        trackerType: TrackerType.counter,
        targetValue: 33,
        iconKey: 'repeat',
        colorToken: 'dhikr',
      );
      await tracker.setItemTimeKeys(trackerItemId: id, keys: [afterFajr]);
      ids.add(id);
    }
    Future<List<String>> listed() async => [
      for (final item
          in (await tracker.watchItemsByTimeKey().first)[afterFajr]!)
        item.id,
    ];

    expect(await listed(), ids);

    final moved = [ids[2], ids[0], ids[1]];
    await tracker.reorderTimeItems(key: afterFajr, orderedItemIds: moved);
    expect(await listed(), moved);

    // Moving one back keeps the rest where they were.
    final again = [ids[2], ids[1], ids[0]];
    await tracker.reorderTimeItems(key: afterFajr, orderedItemIds: again);
    expect(await listed(), again);
  });
}
