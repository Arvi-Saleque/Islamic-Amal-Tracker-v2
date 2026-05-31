part of 'tracker_repository.dart';

extension TrackerRepositoryCategoriesExtension on TrackerRepository {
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
            createdAt: Value(now),
            updatedAt: Value(now),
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
}
