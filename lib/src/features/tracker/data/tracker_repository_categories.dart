part of 'tracker_repository.dart';

extension TrackerRepositoryCategoriesExtension on TrackerRepository {
  Stream<List<TrackerCategory>> watchCategories(TrackerSection section) {
    final query = _database.select(_database.trackerCategories)
      ..where(
        (category) =>
            category.section.equals(section.value) &
            category.isArchived.equals(false) &
            category.deletedAt.isNull(),
      )
      ..orderBy([(category) => OrderingTerm.asc(category.sortOrder)]);

    return query.watch();
  }

  Future<List<TrackerCategory>> getCategories(TrackerSection section) {
    final query = _database.select(_database.trackerCategories)
      ..where(
        (category) =>
            category.section.equals(section.value) &
            category.isArchived.equals(false) &
            category.deletedAt.isNull(),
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
    final deviceId = await _deviceIdService.getOrCreateDeviceId();
    final currentUserId = await _currentUserIdReader();

    return _syncTransaction.runSyncWrite(() async {
      final now = DateTime.now().toUtc();
      final existingCategories = await getCategories(section);
      final id = _idGenerator.newId();

      await _database
          .into(_database.trackerCategories)
          .insert(
            TrackerCategoriesCompanion.insert(
              id: id,
              userId: Value(currentUserId),
              section: section.value,
              name: name,
              description: Value(description),
              iconKey: iconKey,
              colorToken: colorToken,
              sortOrder: existingCategories.length + 1,
              syncStatus: const Value(SyncRecordStatuses.pending),
              createdAt: Value(now),
              updatedAt: Value(now),
              sourceDeviceId: Value(deviceId),
            ),
          );
      final category = (await _getTrackerCategory(id))!;
      await _enqueueTrackerCategoryUpsert(category, baseVersion: 0);

      return id;
    });
  }

  Future<void> updateCategory({
    required String categoryId,
    required String name,
    String? description,
    required String iconKey,
    required String colorToken,
  }) async {
    final deviceId = await _deviceIdService.getOrCreateDeviceId();
    final currentUserId = await _currentUserIdReader();

    await _syncTransaction.runSyncWrite(() async {
      final existing = await _getTrackerCategory(categoryId);
      if (existing == null || existing.deletedAt != null) return;

      final updatedCategory = existing.copyWith(
        userId: Value(existing.userId ?? currentUserId),
        name: name,
        description: Value(description),
        iconKey: iconKey,
        colorToken: colorToken,
        syncStatus: SyncRecordStatuses.pending,
        updatedAt: DateTime.now().toUtc(),
        version: existing.version + 1,
        sourceDeviceId: Value(deviceId),
      );

      await _database
          .into(_database.trackerCategories)
          .insertOnConflictUpdate(updatedCategory);
      await _enqueueTrackerCategoryUpsert(
        updatedCategory,
        baseVersion: existing.version,
      );
    });
  }

  Future<void> archiveCategory(String categoryId) async {
    final deviceId = await _deviceIdService.getOrCreateDeviceId();
    final currentUserId = await _currentUserIdReader();

    await _syncTransaction.runSyncWrite(() async {
      final category = await _getTrackerCategory(categoryId);
      if (category == null || category.deletedAt != null) return;

      final now = DateTime.now().toUtc();
      final childItems =
          await (_database.select(_database.trackerItems)..where(
                (item) =>
                    item.categoryId.equals(categoryId) &
                    item.deletedAt.isNull(),
              ))
              .get();

      for (final item in childItems) {
        await _softDeleteTrackerItem(
          item: item,
          now: now,
          deviceId: deviceId,
          currentUserId: currentUserId,
        );
      }
      await _softDeleteTrackerCategory(
        category: category,
        now: now,
        deviceId: deviceId,
        currentUserId: currentUserId,
      );
    });
  }
}
