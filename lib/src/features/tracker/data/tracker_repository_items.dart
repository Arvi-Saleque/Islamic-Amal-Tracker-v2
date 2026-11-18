part of 'tracker_repository.dart';

extension TrackerRepositoryItemsExtension on TrackerRepository {
  Stream<List<TrackerItem>> watchAllActiveTrackerItems() {
    final query = _database.select(_database.trackerItems)
      ..where((item) => item.isArchived.equals(false) & item.deletedAt.isNull())
      ..orderBy([(item) => OrderingTerm.asc(item.sortOrder)]);

    return query.watch();
  }

  Stream<List<TrackerItem>> watchItems(
    TrackerSection section, {
    DateTime? forDate,
  }) {
    final query = _database.select(_database.trackerItems);

    if (forDate == null) {
      query.where(
        (item) =>
            item.section.equals(section.value) &
            item.isArchived.equals(false) &
            item.deletedAt.isNull(),
      );
    } else {
      final DateTime utcNextDayStart;

      if (forDate.isUtc) {
        utcNextDayStart = DateTime.utc(
          forDate.year,
          forDate.month,
          forDate.day + 1,
        );
      } else {
        utcNextDayStart = DateTime(
          forDate.year,
          forDate.month,
          forDate.day + 1,
        ).toUtc();
      }

      query.where(
        (item) =>
            item.section.equals(section.value) &
            item.createdAt.isSmallerThanValue(utcNextDayStart) &
            (item.deletedAt.isNull() |
                item.deletedAt.isBiggerOrEqualValue(utcNextDayStart)),
      );
    }

    query.orderBy([(item) => OrderingTerm.asc(item.sortOrder)]);

    return query.watch();
  }

  /// This phone's id of a tracker item named by its local or remote id, or
  /// null if there is no such item. Ids from native queues and synced
  /// settings may be either.
  Future<String?> resolveTrackerItemLocalId(String idOrRemoteId) async {
    final byId = await _getTrackerItem(idOrRemoteId);
    if (byId != null) return byId.id;
    final byRemoteId =
        await (_database.select(_database.trackerItems)
              ..where((item) => item.remoteId.equals(idOrRemoteId))
              ..limit(1))
            .getSingleOrNull();
    return byRemoteId?.id;
  }

  Future<List<TrackerItem>> getItems(TrackerSection section) {
    final query = _database.select(_database.trackerItems)
      ..where(
        (item) =>
            item.section.equals(section.value) &
            item.isArchived.equals(false) &
            item.deletedAt.isNull(),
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
    double? sessionTarget,
    String? unit,
    required String iconKey,
    required String colorToken,
    String? metadataJson,
  }) async {
    final syncIdentity = await _syncIdentity();

    return _syncTransaction.runSyncWrite(() async {
      final parentCategory = await _getTrackerCategory(categoryId);

      if (parentCategory == null ||
          parentCategory.isArchived ||
          parentCategory.deletedAt != null) {
        throw ArgumentError.value(
          categoryId,
          'categoryId',
          'Tracker category must exist and be active before adding an item.',
        );
      }

      // A routine habit lives in the hidden daily-amal category.
      final habitInAmalCategory =
          section == TrackerSection.habit &&
          parentCategory.section == TrackerSection.dailyAmal.value;
      if (parentCategory.section != section.value && !habitInAmalCategory) {
        throw ArgumentError.value(
          categoryId,
          'categoryId',
          'Tracker item section must match its parent category section.',
        );
      }

      final now = DateTime.now().toUtc();
      final existingItems = await getItems(section);
      final id = _idGenerator.newId();

      await _database
          .into(_database.trackerItems)
          .insert(
            TrackerItemsCompanion.insert(
              id: id,
              userId: Value(syncIdentity.userId),
              section: section.value,
              categoryId: categoryId,
              title: title,
              description: Value(description),
              trackerType: trackerType.value,
              targetValue: Value(targetValue),
              sessionTarget: Value(sessionTarget),
              unit: Value(unit),
              iconKey: iconKey,
              colorToken: colorToken,
              metadataJson: Value(metadataJson),
              // After the last one; the count clashed with an existing order
              // once an item had been archived.
              sortOrder:
                  existingItems.fold<int>(
                    0,
                    (max, item) => item.sortOrder > max ? item.sortOrder : max,
                  ) +
                  1,
              syncStatus: Value(syncIdentity.syncStatus),
              createdAt: Value(now),
              updatedAt: Value(now),
              sourceDeviceId: Value(syncIdentity.deviceId),
            ),
          );
      final item = (await _getTrackerItem(id))!;
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueTrackerItemUpsert(item, baseVersion: 0);
      }

      return id;
    });
  }

  Future<void> updateTrackerItem({
    required String trackerItemId,
    required String categoryId,
    required String title,
    String? description,
    double? targetValue,
    double? sessionTarget,
    String? unit,
    required String iconKey,
    required String colorToken,
    String? metadataJson,
  }) async {
    await _updateTrackerItemAndEnqueue(
      trackerItemId: trackerItemId,
      validate: (existing) async {
        final targetCategory = await _getTrackerCategory(categoryId);

        if (targetCategory == null ||
            targetCategory.isArchived ||
            targetCategory.deletedAt != null) {
          throw ArgumentError.value(
            categoryId,
            'categoryId',
            'Tracker category must exist and be active before moving an item.',
          );
        }

        if (targetCategory.section != existing.section) {
          throw ArgumentError.value(
            categoryId,
            'categoryId',
            'Tracker item section must match its target category section.',
          );
        }
      },
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        categoryId: categoryId,
        title: title,
        description: Value(description),
        targetValue: Value(targetValue),
        sessionTarget: Value(sessionTarget),
        unit: Value(unit),
        iconKey: iconKey,
        colorToken: colorToken,
        metadataJson: Value(metadataJson),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
  }

  Future<List<ReminderRule>> archiveTrackerItem(String trackerItemId) async {
    final syncIdentity = await _syncIdentity();

    return _syncTransaction.runSyncWrite(() async {
      final item = await _getTrackerItem(trackerItemId);
      if (item == null || item.deletedAt != null) {
        return const <ReminderRule>[];
      }

      return _softDeleteTrackerItem(
        item: item,
        now: DateTime.now().toUtc(),
        syncIdentity: syncIdentity,
      );
    });
  }

  Future<void> updateTrackerItemSortOrder({
    required String trackerItemId,
    required int sortOrder,
  }) async {
    if (sortOrder < 1) {
      throw ArgumentError.value(sortOrder, 'sortOrder', 'Must be positive.');
    }

    await _updateTrackerItemAndEnqueue(
      trackerItemId: trackerItemId,
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        sortOrder: sortOrder,
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
  }

  Future<void> updateTrackerItemReminderEnabled({
    required String trackerItemId,
    required bool enabled,
  }) {
    return _updateTrackerItemAndEnqueue(
      trackerItemId: trackerItemId,
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        reminderEnabled: enabled,
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
  }

  Future<void> updateRoutineSlot(String trackerItemId, String? routineSlot) {
    return _updateTrackerItemRoutineSlot(
      trackerItemId: trackerItemId,
      routineSlot: routineSlot,
    );
  }
}
