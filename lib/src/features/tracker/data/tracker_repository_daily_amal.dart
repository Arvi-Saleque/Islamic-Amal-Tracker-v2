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
        isCompleted: Value(isCompleted),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
  }
}
