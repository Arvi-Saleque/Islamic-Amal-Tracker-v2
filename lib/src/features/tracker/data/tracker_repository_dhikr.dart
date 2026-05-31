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
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();
    final snapshot = await loadTrackerLogSnapshot(_database, trackerItemId);
    final insertedCompletedCount = amount < 0 ? 0 : amount;
    final resolvedActionAt = actionAt ?? now;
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
              snapshotItemCategoryId: Value(snapshot.categoryId),
              snapshotItemCategoryName: Value(snapshot.categoryName),
              snapshotCategoryIconKey: Value(snapshot.categoryIconKey),
              snapshotCategoryColorToken: Value(snapshot.categoryColorToken),
              snapshotTrackerType: Value(snapshot.trackerType),
              snapshotTargetValue: Value(snapshot.targetValue),
              snapshotUnit: Value(snapshot.unit),
              snapshotItemIconKey: Value(snapshot.iconKey),
              snapshotItemColorToken: Value(snapshot.colorToken),
              itemTitleSnapshot: Value(snapshot.itemTitle),
              categoryNameSnapshot: Value(snapshot.categoryName),
              iconKeySnapshot: Value(snapshot.iconKey),
              colorTokenSnapshot: Value(snapshot.colorToken),
              unitSnapshot: Value(snapshot.unit ?? 'times'),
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
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      await _recordDhikrCountChange(
        snapshot: snapshot,
        trackerItemId: trackerItemId,
        source: source,
        actionAt: resolvedActionAt,
        valueBefore: 0,
        valueAfter: insertedCompletedCount,
        targetCount: targetCount,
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
          snapshot.categoryId,
        ),
        snapshotItemCategoryName: _snapshotValueIfMissing(
          existing.snapshotItemCategoryName,
          snapshot.categoryName,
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
          snapshot.iconKey,
        ),
        snapshotItemColorToken: _snapshotValueIfMissing(
          existing.snapshotItemColorToken,
          snapshot.colorToken,
        ),
        itemTitleSnapshot: _snapshotValueIfMissing(
          existing.itemTitleSnapshot,
          snapshot.itemTitle,
        ),
        categoryNameSnapshot: _snapshotValueIfMissing(
          existing.categoryNameSnapshot,
          snapshot.categoryName,
        ),
        iconKeySnapshot: _snapshotValueIfMissing(
          existing.iconKeySnapshot,
          snapshot.iconKey,
        ),
        colorTokenSnapshot: _snapshotValueIfMissing(
          existing.colorTokenSnapshot,
          snapshot.colorToken,
        ),
        unitSnapshot: _snapshotValueIfMissing(
          existing.unitSnapshot,
          snapshot.unit ?? 'times',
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
    await _recordDhikrCountChange(
      snapshot: snapshot,
      trackerItemId: trackerItemId,
      source: source,
      actionAt: resolvedActionAt,
      valueBefore: existing.completedCount,
      valueAfter: safeNextCount,
      targetCount: effectiveTargetCount,
    );
  }

  Future<void> setDhikrCount({
    required String trackerItemId,
    required DateTime date,
    required int completedCount,
    int? targetCount,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();
    final snapshot = await loadTrackerLogSnapshot(_database, trackerItemId);
    final existing =
        await (_database.select(_database.dhikrLogs)..where(
              (log) =>
                  log.trackerItemId.equals(trackerItemId) &
                  log.logDate.equals(logDate),
            ))
            .getSingleOrNull();
    final safeCompletedCount = completedCount < 0 ? 0 : completedCount;
    final resolvedActionAt = actionAt ?? now;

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
              snapshotItemCategoryId: Value(snapshot.categoryId),
              snapshotItemCategoryName: Value(snapshot.categoryName),
              snapshotCategoryIconKey: Value(snapshot.categoryIconKey),
              snapshotCategoryColorToken: Value(snapshot.categoryColorToken),
              snapshotTrackerType: Value(snapshot.trackerType),
              snapshotTargetValue: Value(snapshot.targetValue),
              snapshotUnit: Value(snapshot.unit),
              snapshotItemIconKey: Value(snapshot.iconKey),
              snapshotItemColorToken: Value(snapshot.colorToken),
              itemTitleSnapshot: Value(snapshot.itemTitle),
              categoryNameSnapshot: Value(snapshot.categoryName),
              iconKeySnapshot: Value(snapshot.iconKey),
              colorTokenSnapshot: Value(snapshot.colorToken),
              unitSnapshot: Value(snapshot.unit ?? 'times'),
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
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      await _recordDhikrCountChange(
        snapshot: snapshot,
        trackerItemId: trackerItemId,
        source: source,
        actionAt: resolvedActionAt,
        valueBefore: 0,
        valueAfter: safeCompletedCount,
        targetCount: targetCount,
        isReset: safeCompletedCount == 0,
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
          snapshot.categoryId,
        ),
        snapshotItemCategoryName: _snapshotValueIfMissing(
          existing.snapshotItemCategoryName,
          snapshot.categoryName,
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
          snapshot.iconKey,
        ),
        snapshotItemColorToken: _snapshotValueIfMissing(
          existing.snapshotItemColorToken,
          snapshot.colorToken,
        ),
        itemTitleSnapshot: _snapshotValueIfMissing(
          existing.itemTitleSnapshot,
          snapshot.itemTitle,
        ),
        categoryNameSnapshot: _snapshotValueIfMissing(
          existing.categoryNameSnapshot,
          snapshot.categoryName,
        ),
        iconKeySnapshot: _snapshotValueIfMissing(
          existing.iconKeySnapshot,
          snapshot.iconKey,
        ),
        colorTokenSnapshot: _snapshotValueIfMissing(
          existing.colorTokenSnapshot,
          snapshot.colorToken,
        ),
        unitSnapshot: _snapshotValueIfMissing(
          existing.unitSnapshot,
          snapshot.unit ?? 'times',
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
    await _recordDhikrCountChange(
      snapshot: snapshot,
      trackerItemId: trackerItemId,
      source: source,
      actionAt: resolvedActionAt,
      valueBefore: existing.completedCount,
      valueAfter: safeCompletedCount,
      targetCount: targetCount ?? existing.targetCount,
      isReset: safeCompletedCount == 0,
    );
  }

  Future<void> _recordDhikrCountChange({
    required TrackerLogSnapshot snapshot,
    required String trackerItemId,
    required SmartEventSource source,
    required DateTime actionAt,
    required int valueBefore,
    required int valueAfter,
    required int? targetCount,
    bool isReset = false,
  }) async {
    if (valueBefore == valueAfter) return;

    await _recordTrackerAction(
      snapshot: snapshot,
      itemType: SmartItemType.dhikr,
      trackerItemId: trackerItemId,
      actionType: isReset && valueAfter == 0
          ? SmartActionType.reset
          : valueAfter > valueBefore
          ? SmartActionType.incremented
          : SmartActionType.decremented,
      source: source,
      actionAt: actionAt,
      valueDelta: (valueAfter - valueBefore).toDouble(),
      valueBefore: valueBefore.toDouble(),
      valueAfter: valueAfter.toDouble(),
    );

    if (!_isCompletedCount(
          completedCount: valueBefore,
          targetCount: targetCount,
        ) &&
        _isCompletedCount(
          completedCount: valueAfter,
          targetCount: targetCount,
        )) {
      await _recordTrackerAction(
        snapshot: snapshot,
        itemType: SmartItemType.dhikr,
        trackerItemId: trackerItemId,
        actionType: SmartActionType.completed,
        source: source,
        actionAt: actionAt,
        valueDelta: (valueAfter - valueBefore).toDouble(),
        valueBefore: valueBefore.toDouble(),
        valueAfter: valueAfter.toDouble(),
      );
    }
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
