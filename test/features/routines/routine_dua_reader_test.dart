import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/dua_reader/routine_dua_reader.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/models/routine_item_progress.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/widgets/routine_helpers.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// The routine's dua reader (2026-11-14): which duas it pages through and
/// where it opens.
void main() {
  late AppDatabase database;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  Future<TrackerItem> item(String title, {String? duaId}) async {
    final tracker = buildTestTrackerRepository(database: database);
    final category = (await tracker.getCategories(TrackerSection.dailyAmal))
        .first;
    final id = await tracker.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: title,
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
      metadataJson: duaId == null
          ? null
          : jsonEncode({'source': 'dua', 'duaId': duaId}),
    );
    return (database.select(
      database.trackerItems,
    )..where((row) => row.id.equals(id))).getSingle();
  }

  RoutineItemProgress entry(TrackerItem item, {bool done = false}) =>
      RoutineItemProgress(item: item, progress: done ? 1 : 0, isComplete: done);

  test('pages through the duas only, in routine order', () async {
    final amal = entry(await item('Sadaqah'));
    final first = entry(await item('Ayatul Kursi', duaId: 'd1'), done: true);
    final second = entry(await item('Sayyidul Istighfar', duaId: 'd2'));
    final items = [first, amal, second];

    final refs = routineDuaRefs(items);
    expect([for (final ref in refs) ref.duaId], ['d1', 'd2']);
    expect(routineDuaId(amal.item), isNull);

    // Opens at the first dua not read yet, or where the user tapped.
    expect(routineDuaReaderStart(refs, items), 1);
    expect(
      routineDuaReaderStart(refs, items, startItemId: first.item.id),
      0,
    );

    // All read: back to the first one.
    final allRead = [first, entry(second.item, done: true)];
    expect(routineDuaReaderStart(refs, allRead), 0);
  });
}
