import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

void main() {
  late AppDatabase database;
  late TrackerRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = TrackerRepository(
      database: database,
      idGenerator: IdGenerator(),
    );
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  test('creates custom categories and tracker items', () async {
    final categoryId = await repository.createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Study',
      iconKey: 'school',
      colorToken: 'amal',
    );

    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: 'Read Islamic notes',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    final items = await database.select(database.trackerItems).get();
    final item = items.singleWhere((item) => item.id == itemId);

    expect(item.title, 'Read Islamic notes');
    expect(item.syncStatus, SyncStatus.pendingCreate.value);
    expect(item.isArchived, isFalse);
  });

  test('marks daily amal completion for a date', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Read Surah Mulk',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await repository.setDailyAmalCompletion(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      isCompleted: true,
    );

    final logs = await database.select(database.dailyAmalLogs).get();

    expect(logs, hasLength(1));
    expect(logs.single.isCompleted, isTrue);
    expect(logs.single.syncStatus, SyncStatus.pendingCreate.value);
  });

  test('gets only active tracker items for a section', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final activeItemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Active amal',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    final archivedItemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Removed amal',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await repository.archiveTrackerItem(archivedItemId);

    final activeItems = await repository.getItems(TrackerSection.dailyAmal);

    expect(activeItems.map((item) => item.id), contains(activeItemId));
    expect(activeItems.map((item) => item.id), isNot(contains(archivedItemId)));
  });

  test('archives tracker item without deleting existing logs', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Call parents',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await repository.setDailyAmalCompletion(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      isCompleted: true,
    );
    await repository.archiveTrackerItem(itemId);

    final item = (await database.select(database.trackerItems).get())
        .singleWhere((item) => item.id == itemId);
    final logs = await database.select(database.dailyAmalLogs).get();

    expect(item.isArchived, isTrue);
    expect(item.deletedAt, isNotNull);
    expect(item.syncStatus, SyncStatus.pendingDelete.value);
    expect(logs, hasLength(1));
  });

  test('updates tracker item details', () async {
    final categories = await repository.getCategories(TrackerSection.dailyAmal);
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categories.first.id,
      title: 'Old title',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await repository.updateTrackerItem(
      trackerItemId: itemId,
      categoryId: categories.last.id,
      title: 'New title',
      iconKey: 'menu_book',
      colorToken: 'dua',
    );

    final item = (await database.select(database.trackerItems).get())
        .singleWhere((item) => item.id == itemId);

    expect(item.title, 'New title');
    expect(item.categoryId, categories.last.id);
    expect(item.iconKey, 'menu_book');
    expect(item.syncStatus, SyncStatus.pendingUpdate.value);
  });

  test(
    'archives category and its active items without deleting logs',
    () async {
      final categoryId = await repository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Temporary',
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      final itemId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'Temporary amal',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      await repository.setDailyAmalCompletion(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        isCompleted: true,
      );
      await repository.archiveCategory(categoryId);

      final category = (await database.select(database.trackerCategories).get())
          .singleWhere((category) => category.id == categoryId);
      final item = (await database.select(database.trackerItems).get())
          .singleWhere((item) => item.id == itemId);
      final logs = await database.select(database.dailyAmalLogs).get();

      expect(category.isArchived, isTrue);
      expect(item.isArchived, isTrue);
      expect(logs, hasLength(1));
    },
  );
}
