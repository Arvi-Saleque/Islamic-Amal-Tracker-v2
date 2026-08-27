part of 'tracker_repository.dart';

extension TrackerRepositoryReflectionExtension on TrackerRepository {
  Stream<List<GunahLog>> watchGunahLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.gunahLogs)
      ..where(
        (log) =>
            log.logDate.equalsValue(logDate) &
            log.deletedAt.isNull() &
            log.reflectionType.equals('daily_reflection'),
      );

    return query.watch();
  }

  Future<void> setGunahReflection({
    required String trackerItemId,
    required DateTime date,
    required GunahStatus status,
    int? resistanceCount,
    String? note,
    bool isPrivate = true,
    String reflectionType = 'daily_reflection',
    String? mood,
    String? shortNote,
    String? tomorrowIntention,
    String? mistakeType,
    String? mistakeText,
    String? correctionActionType,
    String? correctionActionText,
    String? correctionStatus,
    int? correctionTarget,
    int? correctionCompletedCount,
    DateTime? correctionCompletedAt,
    String? triggerReason,
    String? preventionPlan,
    String? extraPrivateNote,
  }) async {
    _requireEditableLogDate(date);
    final logDate = AppDateUtils.dateOnly(date);
    final snapshot = await loadTrackerLogSnapshot(
      _database,
      trackerItemId,
      expectedSection: TrackerSection.gunah.value,
    );
    final syncIdentity = await _syncIdentity();
    final safeResistanceCount = resistanceCount == null
        ? null
        : resistanceCount < 0
        ? 0
        : resistanceCount;

    await _syncTransaction.runSyncWrite(() async {
      final now = DateTime.now().toUtc();
      final existing =
          await (_database.select(_database.gunahLogs)..where(
                (log) =>
                    log.trackerItemId.equals(trackerItemId) &
                    log.logDate.equalsValue(logDate),
              ))
              .getSingleOrNull();

      if (existing == null) {
        final logId = _idGenerator.newId();
        final remoteId = const Uuid().v4();

        await _database
            .into(_database.gunahLogs)
            .insert(
              GunahLogsCompanion.insert(
                id: logId,
                remoteId: Value(remoteId),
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
                completedAt: Value(
                  _isCompletedGunahStatus(status) ? now : null,
                ),
                status: Value(status.value),
                resistanceCount: Value(safeResistanceCount),
                note: Value(_blankToNull(note)),
                isPrivate: Value(isPrivate),
                syncStatus: Value(syncIdentity.syncStatus),
                createdAt: Value(now),
                updatedAt: Value(now),
                version: const Value(1),
                sourceDeviceId: Value(syncIdentity.deviceId),
                reflectionType: Value(reflectionType),
                mood: Value(_blankToNull(mood)),
                shortNote: Value(_blankToNull(shortNote)),
                tomorrowIntention: Value(_blankToNull(tomorrowIntention)),
                mistakeType: Value(_blankToNull(mistakeType)),
                mistakeText: Value(_blankToNull(mistakeText)),
                correctionActionType: Value(_blankToNull(correctionActionType)),
                correctionActionText: Value(_blankToNull(correctionActionText)),
                correctionStatus: Value(_blankToNull(correctionStatus)),
                correctionTarget: Value(correctionTarget),
                correctionCompletedCount: Value(correctionCompletedCount),
                correctionCompletedAt: Value(correctionCompletedAt),
                triggerReason: Value(_blankToNull(triggerReason)),
                preventionPlan: Value(_blankToNull(preventionPlan)),
                extraPrivateNote: Value(_blankToNull(extraPrivateNote)),
              ),
            );

        final inserted = (await _getGunahLog(logId))!;
        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueReflectionLogUpsert(inserted, baseVersion: 0);
        }
        return;
      }

      final previousVersion = existing.version;
      final newVersion = previousVersion + 1;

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
            _isCompletedGunahStatus(status)
                ? existing.completedAt ?? now
                : null,
          ),
          status: Value(status.value),
          resistanceCount: Value(safeResistanceCount),
          note: Value(_blankToNull(note)),
          isPrivate: Value(isPrivate),
          syncStatus: Value(syncIdentity.syncStatus),
          updatedAt: Value(now),
          deletedAt: const Value(null),
          version: Value(newVersion),
          sourceDeviceId: Value(syncIdentity.deviceId),
          reflectionType: Value(reflectionType),
          mood: Value(_blankToNull(mood)),
          shortNote: Value(_blankToNull(shortNote)),
          tomorrowIntention: Value(_blankToNull(tomorrowIntention)),
          mistakeType: Value(_blankToNull(mistakeType)),
          mistakeText: Value(_blankToNull(mistakeText)),
          correctionActionType: Value(_blankToNull(correctionActionType)),
          correctionActionText: Value(_blankToNull(correctionActionText)),
          correctionStatus: Value(_blankToNull(correctionStatus)),
          correctionTarget: Value(correctionTarget),
          correctionCompletedCount: Value(correctionCompletedCount),
          correctionCompletedAt: Value(correctionCompletedAt),
          triggerReason: Value(_blankToNull(triggerReason)),
          preventionPlan: Value(_blankToNull(preventionPlan)),
          extraPrivateNote: Value(_blankToNull(extraPrivateNote)),
        ),
      );

      final updated = (await _getGunahLog(existing.id))!;
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueReflectionLogUpsert(
          updated,
          baseVersion: _baseVersionForLocalSyncRow(existing),
        );
      }
    });
  }

  Future<void> deleteGunahReflection({
    required String trackerItemId,
    required DateTime date,
  }) async {
    _requireEditableLogDate(date);
    final logDate = AppDateUtils.dateOnly(date);
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final existing =
          await (_database.select(_database.gunahLogs)..where(
                (log) =>
                    log.trackerItemId.equals(trackerItemId) &
                    log.logDate.equalsValue(logDate) &
                    log.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (existing == null) return;

      final now = DateTime.now().toUtc();
      final deleted = existing.copyWith(
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        deletedAt: Value(now),
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );

      await _database.into(_database.gunahLogs).insertOnConflictUpdate(deleted);
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueReflectionLogDelete(
          deleted,
          baseVersion: _baseVersionForLocalSyncRow(existing),
        );
      }
    });
  }

  Future<void> saveDailyReflection({
    required String trackerItemId,
    required DateTime date,
    required String mood,
    required String shortNote,
    required String tomorrowIntention,
    GunahStatus status = GunahStatus.cleanDay,
  }) async {
    await setGunahReflection(
      trackerItemId: trackerItemId,
      date: date,
      status: status,
      reflectionType: 'daily_reflection',
      mood: mood,
      shortNote: shortNote,
      tomorrowIntention: tomorrowIntention,
    );
  }

  Future<void> addSelfCorrection({
    required String trackerItemId,
    required String mistakeText,
    DateTime? date,
    String? mistakeType,
    String? correctionActionType,
    String? correctionActionText,
    String correctionStatus = 'planned',
    bool isPrivate = true,
  }) async {
    final logDate = date ?? DateTime.now();
    await setGunahReflection(
      trackerItemId: trackerItemId,
      date: logDate,
      status: GunahStatus.needsReflection,
      reflectionType: 'self_correction',
      mistakeType: mistakeType,
      mistakeText: mistakeText,
      correctionActionType: correctionActionType,
      correctionActionText: correctionActionText,
      correctionStatus: correctionStatus,
      isPrivate: isPrivate,
    );
  }

  Future<void> updateSelfCorrectionStatus({
    required String logId,
    required String status,
  }) async {
    final syncIdentity = await _syncIdentity();
    await _syncTransaction.runSyncWrite(() async {
      final now = DateTime.now().toUtc();
      final existing = await _getGunahLog(logId);
      if (existing == null) return;

      _requireEditableLogDate(existing.logDate);

      final previousVersion = existing.version;
      final newVersion = previousVersion + 1;

      final DateTime? completedAt;
      if (status == 'done') {
        completedAt = existing.correctionCompletedAt ?? now;
      } else {
        completedAt = null;
      }

      await (_database.update(
        _database.gunahLogs,
      )..where((log) => log.id.equals(existing.id))).write(
        GunahLogsCompanion(
          correctionStatus: Value(status),
          correctionCompletedAt: Value(completedAt),
          syncStatus: Value(syncIdentity.syncStatus),
          updatedAt: Value(now),
          deletedAt: const Value(null),
          version: Value(newVersion),
          sourceDeviceId: Value(syncIdentity.deviceId),
        ),
      );

      final updated = (await _getGunahLog(existing.id))!;
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueReflectionLogUpsert(
          updated,
          baseVersion: _baseVersionForLocalSyncRow(existing),
        );
      }
    });
  }

  Future<void> markSelfCorrectionDone(String logId) async {
    await updateSelfCorrectionStatus(logId: logId, status: 'done');
  }

  Future<void> markSelfCorrectionSkipped(String logId) async {
    await updateSelfCorrectionStatus(logId: logId, status: 'skipped');
  }

  Stream<List<GunahLog>> watchPendingSelfCorrections() {
    final query = _database.select(_database.gunahLogs)
      ..where(
        (log) =>
            log.reflectionType.equals('self_correction') &
            log.correctionStatus.equals('planned') &
            log.deletedAt.isNull(),
      )
      ..orderBy([
        (log) => OrderingTerm(expression: log.logDate, mode: OrderingMode.desc),
        (log) =>
            OrderingTerm(expression: log.createdAt, mode: OrderingMode.desc),
      ]);
    return query.watch();
  }

  Stream<List<GunahLog>> watchSelfCorrectionHistory() {
    final query = _database.select(_database.gunahLogs)
      ..where(
        (log) =>
            log.reflectionType.equals('self_correction') &
            log.deletedAt.isNull(),
      )
      ..orderBy([
        (log) => OrderingTerm(expression: log.logDate, mode: OrderingMode.desc),
        (log) =>
            OrderingTerm(expression: log.createdAt, mode: OrderingMode.desc),
      ]);
    return query.watch();
  }

  Stream<List<GunahLog>> watchDailyReflectionHistory() {
    final query = _database.select(_database.gunahLogs)
      ..where(
        (log) =>
            log.reflectionType.equals('daily_reflection') &
            log.deletedAt.isNull(),
      )
      ..orderBy([
        (log) => OrderingTerm(expression: log.logDate, mode: OrderingMode.desc),
        (log) =>
            OrderingTerm(expression: log.createdAt, mode: OrderingMode.desc),
      ]);
    return query.watch();
  }
}

bool _isCompletedGunahStatus(GunahStatus status) {
  return status == GunahStatus.cleanDay ||
      status == GunahStatus.resisted ||
      status == GunahStatus.repented;
}
