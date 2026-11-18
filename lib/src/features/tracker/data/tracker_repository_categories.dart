part of 'tracker_repository.dart';

extension TrackerRepositoryCategoriesExtension on TrackerRepository {
  /// The categories of [section]; the hidden routine-habit category is
  /// left out.
  Stream<List<TrackerCategory>> watchCategories(TrackerSection section) {
    final query = _database.select(_database.trackerCategories)
      ..where(
        (category) =>
            category.section.equals(section.value) &
            category.isArchived.equals(false) &
            category.deletedAt.isNull() &
            category.iconKey.equals(routineHabitCategoryIconKey).not(),
      )
      ..orderBy([(category) => OrderingTerm.asc(category.sortOrder)]);

    return query.watch();
  }

  /// The categories of [section]; the hidden routine-habit category is
  /// left out.
  Future<List<TrackerCategory>> getCategories(TrackerSection section) {
    final query = _database.select(_database.trackerCategories)
      ..where(
        (category) =>
            category.section.equals(section.value) &
            category.isArchived.equals(false) &
            category.deletedAt.isNull() &
            category.iconKey.equals(routineHabitCategoryIconKey).not(),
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
    final syncIdentity = await _syncIdentity();

    return _syncTransaction.runSyncWrite(() async {
      final now = DateTime.now().toUtc();
      final existingCategories = await getCategories(section);
      final id = _idGenerator.newId();

      await _database
          .into(_database.trackerCategories)
          .insert(
            TrackerCategoriesCompanion.insert(
              id: id,
              userId: Value(syncIdentity.userId),
              section: section.value,
              name: name,
              description: Value(description),
              iconKey: iconKey,
              colorToken: colorToken,
              sortOrder: existingCategories.length + 1,
              syncStatus: Value(syncIdentity.syncStatus),
              createdAt: Value(now),
              updatedAt: Value(now),
              sourceDeviceId: Value(syncIdentity.deviceId),
            ),
          );
      final category = (await _getTrackerCategory(id))!;
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueTrackerCategoryUpsert(category, baseVersion: 0);
      }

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
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final existing = await _getTrackerCategory(categoryId);
      if (existing == null || existing.deletedAt != null) return;

      final updatedCategory = existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        name: name,
        description: Value(description),
        iconKey: iconKey,
        colorToken: colorToken,
        syncStatus: syncIdentity.syncStatus,
        updatedAt: DateTime.now().toUtc(),
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );

      await _database
          .into(_database.trackerCategories)
          .insertOnConflictUpdate(updatedCategory.toCompanion(false));
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueTrackerCategoryUpsert(
          updatedCategory,
          baseVersion: _baseVersionForLocalSyncRow(existing),
        );
      }
    });
  }

  Future<List<ReminderRule>> archiveCategory(String categoryId) async {
    final syncIdentity = await _syncIdentity();

    return _syncTransaction.runSyncWrite(() async {
      final category = await _getTrackerCategory(categoryId);
      if (category == null || category.deletedAt != null) {
        return const <ReminderRule>[];
      }

      final now = DateTime.now().toUtc();
      final linkedReminderRules = <ReminderRule>[];
      final childItems =
          await (_database.select(_database.trackerItems)..where(
                (item) =>
                    item.categoryId.equals(categoryId) &
                    item.deletedAt.isNull(),
              ))
              .get();

      for (final item in childItems) {
        linkedReminderRules.addAll(
          await _softDeleteTrackerItem(
            item: item,
            now: now,
            syncIdentity: syncIdentity,
          ),
        );
      }
      await _softDeleteTrackerCategory(
        category: category,
        now: now,
        syncIdentity: syncIdentity,
      );

      return linkedReminderRules;
    });
  }
}
