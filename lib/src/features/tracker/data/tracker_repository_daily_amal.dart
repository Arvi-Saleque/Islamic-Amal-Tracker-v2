part of 'tracker_repository.dart';

extension TrackerRepositoryDailyAmalExtension on TrackerRepository {
  Stream<List<DailyAmalLog>> watchDailyAmalLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.dailyAmalLogs)
      ..where((log) => log.logDate.equals(logDate));

    return query.watch();
  }

  Future<void> setDailyAmalCompletion({
    required String trackerItemId,
    required DateTime date,
    required bool isCompleted,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();
    final snapshot = await _snapshotForTrackerItem(
      trackerItemId: trackerItemId,
    );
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
              snapshotItemTitle: Value(snapshot.itemTitle),
              snapshotItemDescription: Value(snapshot.itemDescription),
              snapshotItemCategoryId: Value(snapshot.itemCategoryId),
              snapshotItemCategoryName: Value(snapshot.itemCategoryName),
              snapshotCategoryIconKey: Value(snapshot.categoryIconKey),
              snapshotCategoryColorToken: Value(snapshot.categoryColorToken),
              snapshotTrackerType: Value(snapshot.trackerType),
              snapshotTargetValue: Value(snapshot.targetValue),
              snapshotUnit: Value(snapshot.unit),
              snapshotItemIconKey: Value(snapshot.itemIconKey),
              snapshotItemColorToken: Value(snapshot.itemColorToken),
              completedValue: Value(isCompleted ? 1.0 : 0.0),
              targetValueSnapshot: Value(snapshot.targetValue),
              unitSnapshot: Value(snapshot.unit),
              trackerTypeSnapshot: Value(snapshot.trackerType),
              itemTitleSnapshot: Value(snapshot.itemTitle),
              categoryNameSnapshot: Value(snapshot.itemCategoryName),
              iconKeySnapshot: Value(snapshot.itemIconKey),
              colorTokenSnapshot: Value(snapshot.itemColorToken),
              loggedAt: Value(now),
              completedAt: Value(isCompleted ? now : null),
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
        snapshotItemTitle: _snapshotValueIfMissing(
          existing.snapshotItemTitle,
          snapshot.itemTitle,
        ),
        snapshotItemDescription: _snapshotValueIfMissing(
          existing.snapshotItemDescription,
          snapshot.itemDescription,
        ),
        snapshotItemCategoryId: _snapshotValueIfMissing(
          existing.snapshotItemCategoryId,
          snapshot.itemCategoryId,
        ),
        snapshotItemCategoryName: _snapshotValueIfMissing(
          existing.snapshotItemCategoryName,
          snapshot.itemCategoryName,
        ),
        snapshotCategoryIconKey: _snapshotValueIfMissing(
          existing.snapshotCategoryIconKey,
          snapshot.categoryIconKey,
        ),
        snapshotCategoryColorToken: _snapshotValueIfMissing(
          existing.snapshotCategoryColorToken,
          snapshot.categoryColorToken,
        ),
        snapshotTrackerType: _snapshotValueIfMissing(
          existing.snapshotTrackerType,
          snapshot.trackerType,
        ),
        snapshotTargetValue: _snapshotValueIfMissing(
          existing.snapshotTargetValue,
          snapshot.targetValue,
        ),
        snapshotUnit: _snapshotValueIfMissing(
          existing.snapshotUnit,
          snapshot.unit,
        ),
        snapshotItemIconKey: _snapshotValueIfMissing(
          existing.snapshotItemIconKey,
          snapshot.itemIconKey,
        ),
        snapshotItemColorToken: _snapshotValueIfMissing(
          existing.snapshotItemColorToken,
          snapshot.itemColorToken,
        ),
        completedValue: Value(isCompleted ? 1.0 : 0.0),
        targetValueSnapshot: _snapshotValueIfMissing(
          existing.targetValueSnapshot,
          snapshot.targetValue,
        ),
        unitSnapshot: _snapshotValueIfMissing(
          existing.unitSnapshot,
          snapshot.unit,
        ),
        trackerTypeSnapshot: _snapshotValueIfMissing(
          existing.trackerTypeSnapshot,
          snapshot.trackerType,
        ),
        itemTitleSnapshot: _snapshotValueIfMissing(
          existing.itemTitleSnapshot,
          snapshot.itemTitle,
        ),
        categoryNameSnapshot: _snapshotValueIfMissing(
          existing.categoryNameSnapshot,
          snapshot.itemCategoryName,
        ),
        iconKeySnapshot: _snapshotValueIfMissing(
          existing.iconKeySnapshot,
          snapshot.itemIconKey,
        ),
        colorTokenSnapshot: _snapshotValueIfMissing(
          existing.colorTokenSnapshot,
          snapshot.itemColorToken,
        ),
        loggedAt: _snapshotValueIfMissing(existing.loggedAt, now),
        completedAt: Value(isCompleted ? existing.completedAt ?? now : null),
        isCompleted: Value(isCompleted),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
  }
}
