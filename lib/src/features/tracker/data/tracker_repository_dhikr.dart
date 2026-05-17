part of 'tracker_repository.dart';

extension TrackerRepositoryDhikrExtension on TrackerRepository {
  Stream<List<DhikrLog>> watchDhikrLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.dhikrLogs)
      ..where((log) => log.logDate.equals(logDate));

    return query.watch();
  }

  Future<void> addDhikrCount({
    required String trackerItemId,
    required DateTime date,
    required int amount,
    int? targetCount,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();
    final snapshot = await _snapshotForTrackerItem(
      trackerItemId: trackerItemId,
      targetValue: targetCount?.toDouble(),
    );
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
    final snapshot = await _snapshotForTrackerItem(
      trackerItemId: trackerItemId,
      targetValue: targetCount?.toDouble(),
    );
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
        targetCount: Value(targetCount ?? existing.targetCount),
        completedCount: Value(safeCompletedCount),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
  }
}
