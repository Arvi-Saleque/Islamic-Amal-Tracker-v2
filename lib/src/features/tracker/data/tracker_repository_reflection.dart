part of 'tracker_repository.dart';

extension TrackerRepositoryReflectionExtension on TrackerRepository {
  Stream<List<GunahLog>> watchGunahLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.gunahLogs)
      ..where((log) => log.logDate.equals(logDate));

    return query.watch();
  }

  Future<void> setGunahReflection({
    required String trackerItemId,
    required DateTime date,
    required GunahStatus status,
    int? resistanceCount,
    String? note,
    bool isPrivate = true,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();
    final snapshot = await loadTrackerLogSnapshot(_database, trackerItemId);
    final existing =
        await (_database.select(_database.gunahLogs)..where(
              (log) =>
                  log.trackerItemId.equals(trackerItemId) &
                  log.logDate.equals(logDate),
            ))
            .getSingleOrNull();
    final safeResistanceCount = resistanceCount == null
        ? null
        : resistanceCount < 0
        ? 0
        : resistanceCount;

    if (existing == null) {
      await _database
          .into(_database.gunahLogs)
          .insert(
            GunahLogsCompanion.insert(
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
              trackerTypeSnapshot: Value(snapshot.trackerType),
              loggedAt: Value(now),
              completedAt: Value(_isCompletedGunahStatus(status) ? now : null),
              status: Value(status.value),
              resistanceCount: Value(safeResistanceCount),
              note: Value(_blankToNull(note)),
              isPrivate: Value(isPrivate),
              syncStatus: Value(SyncStatus.pendingCreate.value),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      return;
    }

    await (_database.update(
      _database.gunahLogs,
    )..where((log) => log.id.equals(existing.id))).write(
      GunahLogsCompanion(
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
        trackerTypeSnapshot: _snapshotValueIfMissing(
          existing.trackerTypeSnapshot,
          snapshot.trackerType,
        ),
        loggedAt: _snapshotValueIfMissing(existing.loggedAt, now),
        completedAt: Value(
          _isCompletedGunahStatus(status) ? existing.completedAt ?? now : null,
        ),
        status: Value(status.value),
        resistanceCount: Value(safeResistanceCount),
        note: Value(_blankToNull(note)),
        isPrivate: Value(isPrivate),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
  }
}

bool _isCompletedGunahStatus(GunahStatus status) {
  return status == GunahStatus.cleanDay ||
      status == GunahStatus.resisted ||
      status == GunahStatus.repented;
}
