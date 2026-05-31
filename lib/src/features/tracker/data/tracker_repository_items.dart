part of 'tracker_repository.dart';

extension TrackerRepositoryItemsExtension on TrackerRepository {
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
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    return id;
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
    String? metadataJson,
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
        metadataJson: Value(metadataJson),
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

  Future<void> updateRoutineSlot(
    String trackerItemId,
    String? routineSlot,
  ) async {
    await (_database.update(
      _database.trackerItems,
    )..where((item) => item.id.equals(trackerItemId))).write(
      TrackerItemsCompanion(
        routineSlot: Value(routineSlot),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
