import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';

final trackerRepositoryProvider = Provider<TrackerRepository>((ref) {
  return TrackerRepository(
    database: ref.watch(appDatabaseProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
});

class TrackerRepository {
  TrackerRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
  }) : _database = database,
       _idGenerator = idGenerator;

  final AppDatabase _database;
  final IdGenerator _idGenerator;

  Stream<List<TrackerCategory>> watchCategories(TrackerSection section) {
    final query = _database.select(_database.trackerCategories)
      ..where(
        (category) =>
            category.section.equals(section.value) &
            category.isArchived.equals(false),
      )
      ..orderBy([(category) => OrderingTerm.asc(category.sortOrder)]);

    return query.watch();
  }

  Future<List<TrackerCategory>> getCategories(TrackerSection section) {
    final query = _database.select(_database.trackerCategories)
      ..where(
        (category) =>
            category.section.equals(section.value) &
            category.isArchived.equals(false),
      )
      ..orderBy([(category) => OrderingTerm.asc(category.sortOrder)]);

    return query.get();
  }

  Stream<List<TrackerItem>> watchItems(TrackerSection section) {
    final query = _database.select(_database.trackerItems)
      ..where(
        (item) =>
            item.section.equals(section.value) & item.isArchived.equals(false),
      )
      ..orderBy([(item) => OrderingTerm.asc(item.sortOrder)]);

    return query.watch();
  }

  Future<List<TrackerItem>> getItems(TrackerSection section) {
    final query = _database.select(_database.trackerItems)
      ..where(
        (item) =>
            item.section.equals(section.value) & item.isArchived.equals(false),
      )
      ..orderBy([(item) => OrderingTerm.asc(item.sortOrder)]);

    return query.get();
  }

  Stream<List<DailyAmalLog>> watchDailyAmalLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.dailyAmalLogs)
      ..where((log) => log.logDate.equals(logDate));

    return query.watch();
  }

  Stream<List<DhikrLog>> watchDhikrLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.dhikrLogs)
      ..where((log) => log.logDate.equals(logDate));

    return query.watch();
  }

  Stream<List<ReadingLog>> watchReadingLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.readingLogs)
      ..where((log) => log.logDate.equals(logDate));

    return query.watch();
  }

  Stream<List<GunahLog>> watchGunahLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.gunahLogs)
      ..where((log) => log.logDate.equals(logDate));

    return query.watch();
  }

  Future<String> createCategory({
    required TrackerSection section,
    required String name,
    String? description,
    required String iconKey,
    required String colorToken,
  }) async {
    final now = DateTime.now();
    final existingCategories = await getCategories(section);
    final id = _idGenerator.newId();

    await _database
        .into(_database.trackerCategories)
        .insert(
          TrackerCategoriesCompanion.insert(
            id: id,
            section: section.value,
            name: name,
            description: Value(description),
            iconKey: iconKey,
            colorToken: colorToken,
            sortOrder: existingCategories.length + 1,
            syncStatus: Value(SyncStatus.pendingCreate.value),
            createdAt: now,
            updatedAt: now,
          ),
        );

    return id;
  }

  Future<void> updateCategory({
    required String categoryId,
    required String name,
    String? description,
    required String iconKey,
    required String colorToken,
  }) async {
    await (_database.update(
      _database.trackerCategories,
    )..where((category) => category.id.equals(categoryId))).write(
      TrackerCategoriesCompanion(
        name: Value(name),
        description: Value(description),
        iconKey: Value(iconKey),
        colorToken: Value(colorToken),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> archiveCategory(String categoryId) async {
    final now = DateTime.now();

    await _database.transaction(() async {
      await (_database.update(
        _database.trackerCategories,
      )..where((category) => category.id.equals(categoryId))).write(
        TrackerCategoriesCompanion(
          isArchived: const Value(true),
          deletedAt: Value(now),
          syncStatus: Value(SyncStatus.pendingDelete.value),
          updatedAt: Value(now),
        ),
      );

      await (_database.update(
        _database.trackerItems,
      )..where((item) => item.categoryId.equals(categoryId))).write(
        TrackerItemsCompanion(
          isArchived: const Value(true),
          deletedAt: Value(now),
          syncStatus: Value(SyncStatus.pendingDelete.value),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<String> createTrackerItem({
    required TrackerSection section,
    required String categoryId,
    required String title,
    required TrackerType trackerType,
    String? description,
    double? targetValue,
    String? unit,
    required String iconKey,
    required String colorToken,
    String? metadataJson,
  }) async {
    final now = DateTime.now();
    final existingItems = await (_database.select(
      _database.trackerItems,
    )..where((item) => item.section.equals(section.value))).get();
    final id = _idGenerator.newId();

    await _database
        .into(_database.trackerItems)
        .insert(
          TrackerItemsCompanion.insert(
            id: id,
            section: section.value,
            categoryId: categoryId,
            title: title,
            description: Value(description),
            trackerType: trackerType.value,
            targetValue: Value(targetValue),
            unit: Value(unit),
            iconKey: iconKey,
            colorToken: colorToken,
            metadataJson: Value(metadataJson),
            sortOrder: existingItems.length + 1,
            syncStatus: Value(SyncStatus.pendingCreate.value),
            createdAt: now,
            updatedAt: now,
          ),
        );

    return id;
  }

  Future<AddDuaToDailyAmalResult> addDuaToDailyAmal(DuaEntry dua) async {
    final existingItems = await getItems(TrackerSection.dailyAmal);
    TrackerItem? existingItem;
    for (final item in existingItems) {
      final metadata = _decodeMetadata(item.metadataJson);
      if (metadata['source'] == 'dua' && metadata['duaId'] == dua.id) {
        existingItem = item;
        break;
      }
    }

    if (existingItem != null) {
      return AddDuaToDailyAmalResult(
        trackerItemId: existingItem.id,
        wasCreated: false,
      );
    }

    final categoryId = await _ensureDailyAmalDuaCategory();
    final trackerItemId = await createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: dua.title,
      trackerType: TrackerType.boolean,
      description: dua.englishMeaning,
      iconKey: 'menu_book',
      colorToken: 'amal',
      metadataJson: jsonEncode({
        'source': 'dua',
        'duaId': dua.id,
        'sourceReference': dua.sourceReference,
      }),
    );

    return AddDuaToDailyAmalResult(
      trackerItemId: trackerItemId,
      wasCreated: true,
    );
  }

  Future<String> _ensureDailyAmalDuaCategory() async {
    final categories = await getCategories(TrackerSection.dailyAmal);
    final existing = categories.where(
      (category) => category.name.trim().toLowerCase() == 'dua',
    );

    if (existing.isNotEmpty) {
      return existing.first.id;
    }

    return createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Dua',
      iconKey: 'checklist',
      colorToken: 'amal',
    );
  }

  Future<void> updateTrackerItem({
    required String trackerItemId,
    required String categoryId,
    required String title,
    String? description,
    double? targetValue,
    String? unit,
    required String iconKey,
    required String colorToken,
  }) async {
    await (_database.update(
      _database.trackerItems,
    )..where((item) => item.id.equals(trackerItemId))).write(
      TrackerItemsCompanion(
        categoryId: Value(categoryId),
        title: Value(title),
        description: Value(description),
        targetValue: Value(targetValue),
        unit: Value(unit),
        iconKey: Value(iconKey),
        colorToken: Value(colorToken),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> archiveTrackerItem(String trackerItemId) async {
    await (_database.update(
      _database.trackerItems,
    )..where((item) => item.id.equals(trackerItemId))).write(
      TrackerItemsCompanion(
        isArchived: const Value(true),
        deletedAt: Value(DateTime.now()),
        syncStatus: Value(SyncStatus.pendingDelete.value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateTrackerItemRoutineSlot({
    required String trackerItemId,
    required RoutineSlot? slot,
  }) async {
    await (_database.update(
      _database.trackerItems,
    )..where((item) => item.id.equals(trackerItemId))).write(
      TrackerItemsCompanion(
        routineSlot: Value(slot?.value),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Stream<Map<RoutineSlot, List<TrackerItem>>> watchItemsByRoutineSlot() {
    final query = _database.select(_database.trackerItems)
      ..where(
        (item) =>
            item.isArchived.equals(false) &
            item.routineSlot.isNotNull() &
            item.deletedAt.isNull(),
      )
      ..orderBy([(item) => OrderingTerm.asc(item.sortOrder)]);

    return query.watch().map((items) {
      final grouped = <RoutineSlot, List<TrackerItem>>{};
      for (final item in items) {
        final slot = RoutineSlot.fromValue(item.routineSlot);
        if (slot != null) {
          grouped.putIfAbsent(slot, () => []).add(item);
        }
      }
      return grouped;
    });
  }

  Future<void> setDailyAmalCompletion({
    required String trackerItemId,
    required DateTime date,
    required bool isCompleted,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();
    final existing =
        await (_database.select(_database.dailyAmalLogs)..where(
              (log) =>
                  log.trackerItemId.equals(trackerItemId) &
                  log.logDate.equals(logDate),
            ))
            .getSingleOrNull();

    if (existing == null) {
      await _database
          .into(_database.dailyAmalLogs)
          .insert(
            DailyAmalLogsCompanion.insert(
              id: _idGenerator.newId(),
              trackerItemId: trackerItemId,
              logDate: logDate,
              isCompleted: Value(isCompleted),
              syncStatus: Value(SyncStatus.pendingCreate.value),
              createdAt: now,
              updatedAt: now,
            ),
          );
      return;
    }

    await (_database.update(
      _database.dailyAmalLogs,
    )..where((log) => log.id.equals(existing.id))).write(
      DailyAmalLogsCompanion(
        isCompleted: Value(isCompleted),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> addDhikrCount({
    required String trackerItemId,
    required DateTime date,
    required int amount,
    int? targetCount,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();
    final existing =
        await (_database.select(_database.dhikrLogs)..where(
              (log) =>
                  log.trackerItemId.equals(trackerItemId) &
                  log.logDate.equals(logDate),
            ))
            .getSingleOrNull();

    if (existing == null) {
      await _database
          .into(_database.dhikrLogs)
          .insert(
            DhikrLogsCompanion.insert(
              id: _idGenerator.newId(),
              trackerItemId: trackerItemId,
              logDate: logDate,
              targetCount: Value(targetCount),
              completedCount: Value(amount < 0 ? 0 : amount),
              sessionCount: Value(amount > 0 ? 1 : 0),
              syncStatus: Value(SyncStatus.pendingCreate.value),
              createdAt: now,
              updatedAt: now,
            ),
          );
      return;
    }

    final nextCount = existing.completedCount + amount;

    await (_database.update(
      _database.dhikrLogs,
    )..where((log) => log.id.equals(existing.id))).write(
      DhikrLogsCompanion(
        targetCount: Value(targetCount ?? existing.targetCount),
        completedCount: Value(nextCount < 0 ? 0 : nextCount),
        sessionCount: Value(
          amount > 0 ? existing.sessionCount + 1 : existing.sessionCount,
        ),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> setDhikrCount({
    required String trackerItemId,
    required DateTime date,
    required int completedCount,
    int? targetCount,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();
    final existing =
        await (_database.select(_database.dhikrLogs)..where(
              (log) =>
                  log.trackerItemId.equals(trackerItemId) &
                  log.logDate.equals(logDate),
            ))
            .getSingleOrNull();
    final safeCompletedCount = completedCount < 0 ? 0 : completedCount;

    if (existing == null) {
      await _database
          .into(_database.dhikrLogs)
          .insert(
            DhikrLogsCompanion.insert(
              id: _idGenerator.newId(),
              trackerItemId: trackerItemId,
              logDate: logDate,
              targetCount: Value(targetCount),
              completedCount: Value(safeCompletedCount),
              sessionCount: Value(safeCompletedCount > 0 ? 1 : 0),
              syncStatus: Value(SyncStatus.pendingCreate.value),
              createdAt: now,
              updatedAt: now,
            ),
          );
      return;
    }

    await (_database.update(
      _database.dhikrLogs,
    )..where((log) => log.id.equals(existing.id))).write(
      DhikrLogsCompanion(
        targetCount: Value(targetCount ?? existing.targetCount),
        completedCount: Value(safeCompletedCount),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> setReadingProgress({
    required String trackerItemId,
    required DateTime date,
    required ReadingType readingType,
    required double completedValue,
    required ReadingUnit unit,
    double? targetValue,
    String? sourceName,
    String? startReference,
    String? endReference,
    int? durationMinutes,
    String? note,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();
    final existing =
        await (_database.select(_database.readingLogs)..where(
              (log) =>
                  log.trackerItemId.equals(trackerItemId) &
                  log.logDate.equals(logDate),
            ))
            .getSingleOrNull();
    final safeCompletedValue = completedValue < 0 ? 0.0 : completedValue;

    if (existing == null) {
      await _database
          .into(_database.readingLogs)
          .insert(
            ReadingLogsCompanion.insert(
              id: _idGenerator.newId(),
              trackerItemId: trackerItemId,
              logDate: logDate,
              readingType: Value(readingType.value),
              targetValue: Value(targetValue),
              completedValue: Value(safeCompletedValue),
              unit: Value(unit.value),
              sourceName: Value(_blankToNull(sourceName)),
              startReference: Value(_blankToNull(startReference)),
              endReference: Value(_blankToNull(endReference)),
              durationMinutes: Value(durationMinutes),
              note: Value(_blankToNull(note)),
              syncStatus: Value(SyncStatus.pendingCreate.value),
              createdAt: now,
              updatedAt: now,
            ),
          );
      return;
    }

    await (_database.update(
      _database.readingLogs,
    )..where((log) => log.id.equals(existing.id))).write(
      ReadingLogsCompanion(
        readingType: Value(readingType.value),
        targetValue: Value(targetValue ?? existing.targetValue),
        completedValue: Value(safeCompletedValue),
        unit: Value(unit.value),
        sourceName: Value(_blankToNull(sourceName)),
        startReference: Value(_blankToNull(startReference)),
        endReference: Value(_blankToNull(endReference)),
        durationMinutes: Value(durationMinutes),
        note: Value(_blankToNull(note)),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> setGunahReflection({
    required String trackerItemId,
    required DateTime date,
    required GunahStatus status,
    int? resistanceCount,
    String? note,
    bool isPrivate = true,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();
    final existing =
        await (_database.select(_database.gunahLogs)..where(
              (log) =>
                  log.trackerItemId.equals(trackerItemId) &
                  log.logDate.equals(logDate),
            ))
            .getSingleOrNull();
    final safeResistanceCount = resistanceCount == null
        ? null
        : resistanceCount < 0
        ? 0
        : resistanceCount;

    if (existing == null) {
      await _database
          .into(_database.gunahLogs)
          .insert(
            GunahLogsCompanion.insert(
              id: _idGenerator.newId(),
              trackerItemId: trackerItemId,
              logDate: logDate,
              status: Value(status.value),
              resistanceCount: Value(safeResistanceCount),
              note: Value(_blankToNull(note)),
              isPrivate: Value(isPrivate),
              syncStatus: Value(SyncStatus.pendingCreate.value),
              createdAt: now,
              updatedAt: now,
            ),
          );
      return;
    }

    await (_database.update(
      _database.gunahLogs,
    )..where((log) => log.id.equals(existing.id))).write(
      GunahLogsCompanion(
        status: Value(status.value),
        resistanceCount: Value(safeResistanceCount),
        note: Value(_blankToNull(note)),
        isPrivate: Value(isPrivate),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
  }
}

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    return null;
  }
  return trimmed;
}

Map<String, Object?> _decodeMetadata(String? metadataJson) {
  if (metadataJson == null || metadataJson.trim().isEmpty) {
    return const {};
  }

  try {
    final decoded = jsonDecode(metadataJson);
    if (decoded is Map<String, Object?>) {
      return decoded;
    }
  } on FormatException {
    return const {};
  }

  return const {};
}

class AddDuaToDailyAmalResult {
  const AddDuaToDailyAmalResult({
    required this.trackerItemId,
    required this.wasCreated,
  });

  final String trackerItemId;
  final bool wasCreated;
}
