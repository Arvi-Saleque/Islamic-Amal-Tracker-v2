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
              status: Value(status.value),
              resistanceCount: Value(safeResistanceCount),
              note: Value(_blankToNull(note)),
              isPrivate: Value(isPrivate),
              syncStatus: Value(SyncStatus.pendingCreate.value),
              createdAt: now,
              updatedAt: now,
            ),
          );
      return;
    }

    await (_database.update(
      _database.gunahLogs,
    )..where((log) => log.id.equals(existing.id))).write(
      GunahLogsCompanion(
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
