part of 'tracker_repository.dart';

extension TrackerRepositoryReadingExtension on TrackerRepository {
  Stream<List<ReadingLog>> watchReadingLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.readingLogs)
      ..where((log) => log.logDate.equals(logDate));

    return query.watch();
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
    final snapshot = await _snapshotForTrackerItem(
      trackerItemId: trackerItemId,
      targetValue: targetValue,
      unit: unit.value,
    );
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
              targetValueSnapshot: Value(snapshot.targetValue),
              unitSnapshot: Value(snapshot.unit),
              trackerTypeSnapshot: Value(snapshot.trackerType),
              loggedAt: Value(now),
              completedAt: Value(
                _isCompletedValue(
                      completedValue: safeCompletedValue,
                      targetValue: targetValue,
                    )
                    ? now
                    : null,
              ),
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
        loggedAt: _snapshotValueIfMissing(existing.loggedAt, now),
        completedAt: Value(
          _isCompletedValue(
                completedValue: safeCompletedValue,
                targetValue: targetValue ?? existing.targetValue,
              )
              ? existing.completedAt ?? now
              : null,
        ),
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
}

bool _isCompletedValue({
  required double completedValue,
  required double? targetValue,
}) {
  return targetValue != null &&
      targetValue > 0 &&
      completedValue >= targetValue;
}
