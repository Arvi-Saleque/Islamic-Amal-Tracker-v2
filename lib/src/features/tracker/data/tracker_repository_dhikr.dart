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
    final insertedCompletedCount = amount < 0 ? 0 : amount;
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
              itemTitleSnapshot: Value(snapshot.itemTitle),
              categoryNameSnapshot: Value(snapshot.itemCategoryName),
              iconKeySnapshot: Value(snapshot.itemIconKey),
              colorTokenSnapshot: Value(snapshot.itemColorToken),
              unitSnapshot: Value(snapshot.unit),
              trackerTypeSnapshot: Value(snapshot.trackerType),
              loggedAt: Value(now),
              completedAt: Value(
                _isCompletedCount(
                      completedCount: insertedCompletedCount,
                      targetCount: targetCount,
                    )
                    ? now
                    : null,
              ),
              targetCount: Value(targetCount),
              completedCount: Value(insertedCompletedCount),
              sessionCount: Value(amount > 0 ? 1 : 0),
              syncStatus: Value(SyncStatus.pendingCreate.value),
              createdAt: now,
              updatedAt: now,
            ),
          );
      return;
    }

    final nextCount = existing.completedCount + amount;
    final safeNextCount = nextCount < 0 ? 0 : nextCount;
    final effectiveTargetCount = targetCount ?? existing.targetCount;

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
        unitSnapshot: _snapshotValueIfMissing(
          existing.unitSnapshot,
          snapshot.unit,
        ),
        trackerTypeSnapshot: _snapshotValueIfMissing(
          existing.trackerTypeSnapshot,
          snapshot.trackerType,
        ),
        loggedAt: _snapshotValueIfMissing(existing.loggedAt, now),
        completedAt: Value(
          _isCompletedCount(
                completedCount: safeNextCount,
                targetCount: effectiveTargetCount,
              )
              ? existing.completedAt ?? now
              : null,
        ),
        targetCount: Value(effectiveTargetCount),
        completedCount: Value(safeNextCount),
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
              itemTitleSnapshot: Value(snapshot.itemTitle),
              categoryNameSnapshot: Value(snapshot.itemCategoryName),
              iconKeySnapshot: Value(snapshot.itemIconKey),
              colorTokenSnapshot: Value(snapshot.itemColorToken),
              unitSnapshot: Value(snapshot.unit),
              trackerTypeSnapshot: Value(snapshot.trackerType),
              loggedAt: Value(now),
              completedAt: Value(
                _isCompletedCount(
                      completedCount: safeCompletedCount,
                      targetCount: targetCount,
                    )
                    ? now
                    : null,
              ),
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
        unitSnapshot: _snapshotValueIfMissing(
          existing.unitSnapshot,
          snapshot.unit,
        ),
        trackerTypeSnapshot: _snapshotValueIfMissing(
          existing.trackerTypeSnapshot,
          snapshot.trackerType,
        ),
        loggedAt: _snapshotValueIfMissing(existing.loggedAt, now),
        completedAt: Value(
          _isCompletedCount(
                completedCount: safeCompletedCount,
                targetCount: targetCount ?? existing.targetCount,
              )
              ? existing.completedAt ?? now
              : null,
        ),
        targetCount: Value(targetCount ?? existing.targetCount),
        completedCount: Value(safeCompletedCount),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
  }
}

bool _isCompletedCount({
  required int completedCount,
  required int? targetCount,
}) {
  return targetCount != null &&
      targetCount > 0 &&
      completedCount >= targetCount;
}
