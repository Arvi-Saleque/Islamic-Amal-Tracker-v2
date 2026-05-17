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
