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
      // A daily reflection and a self-correction on the same item and day are
      // separate logs, and every saved self-correction is a new entry (its
      // status is changed later by id).
      final existing = reflectionType == _selfCorrectionReflectionType
          ? null
          : await _findGunahLogForType(
              trackerItemId: trackerItemId,
              logDate: logDate,
              reflectionType: reflectionType,
            );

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
          // Fields a caller did not pass (null) are kept, so logging the
          // status from the item sheet does not wipe that day's muhasabah.
          // Pass '' to clear a text field.
          mood: _keepUnlessPassed(mood),
          shortNote: _keepUnlessPassed(shortNote),
          tomorrowIntention: _keepUnlessPassed(tomorrowIntention),
          mistakeType: _keepUnlessPassed(mistakeType),
          mistakeText: _keepUnlessPassed(mistakeText),
          correctionActionType: _keepUnlessPassed(correctionActionType),
          correctionActionText: _keepUnlessPassed(correctionActionText),
          correctionStatus: _keepUnlessPassed(correctionStatus),
          correctionTarget: correctionTarget == null
              ? const Value.absent()
              : Value(correctionTarget),
          correctionCompletedCount: correctionCompletedCount == null
              ? const Value.absent()
              : Value(correctionCompletedCount),
          correctionCompletedAt: correctionCompletedAt == null
              ? const Value.absent()
              : Value(correctionCompletedAt),
          triggerReason: _keepUnlessPassed(triggerReason),
          preventionPlan: _keepUnlessPassed(preventionPlan),
          extraPrivateNote: _keepUnlessPassed(extraPrivateNote),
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
    String reflectionType = _dailyReflectionType,
  }) async {
    _requireEditableLogDate(date);
    final logDate = AppDateUtils.dateOnly(date);
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final existing = await _findGunahLogForType(
        trackerItemId: trackerItemId,
        logDate: logDate,
        reflectionType: reflectionType,
        activeOnly: true,
      );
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

  /// The log of [reflectionType] for an item and day. Rows written before the
  /// type column existed count as daily reflections.
  Future<GunahLog?> _findGunahLogForType({
    required String trackerItemId,
    required DateTime logDate,
    required String reflectionType,
    bool activeOnly = false,
  }) async {
    final query = _database.select(_database.gunahLogs)
      ..where(
        (log) =>
            log.trackerItemId.equals(trackerItemId) &
            log.logDate.equalsValue(logDate) &
            log.reflectionType.equals(reflectionType) &
            (activeOnly ? log.deletedAt.isNull() : const Constant(true)),
      )
      ..orderBy([
        // Prefer a live row over a deleted one, then the newest.
        (log) => OrderingTerm(
          expression: log.deletedAt.isNull(),
          mode: OrderingMode.desc,
        ),
        (log) =>
            OrderingTerm(expression: log.updatedAt, mode: OrderingMode.desc),
      ])
      ..limit(1);
    return query.getSingleOrNull();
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
      reflectionType: _dailyReflectionType,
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
      reflectionType: _selfCorrectionReflectionType,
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

  /// Deletes one muhasabah entry (a daily reflection or a self-correction)
  /// by id, whatever its date: it is the user's private note (Play review,
  /// 2026-11: old test entries could not be removed).
  Future<void> deleteReflectionLog(String logId) async {
    final syncIdentity = await _syncIdentity();
    await _syncTransaction.runSyncWrite(() async {
      final existing = await _getGunahLog(logId);
      if (existing == null || existing.deletedAt != null) return;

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

  /// Changes a saved self-correction, within the edit window of its day.
  /// Every field is stored as given: a blank text clears it.
  Future<void> updateSelfCorrection({
    required String logId,
    required String mistakeText,
    required String correctionStatus,
    String? mistakeType,
    String? correctionActionType,
    String? correctionActionText,
    int? correctionTarget,
    int? correctionCompletedCount,
    String? triggerReason,
    String? note,
    String? preventionPlan,
    String? extraPrivateNote,
  }) async {
    final syncIdentity = await _syncIdentity();
    await _syncTransaction.runSyncWrite(() async {
      final existing = await _getGunahLog(logId);
      if (existing == null ||
          existing.deletedAt != null ||
          existing.reflectionType != _selfCorrectionReflectionType) {
        return;
      }
      _requireEditableLogDate(existing.logDate);

      final now = DateTime.now().toUtc();
      await (_database.update(
        _database.gunahLogs,
      )..where((log) => log.id.equals(existing.id))).write(
        GunahLogsCompanion(
          mistakeType: Value(_blankToNull(mistakeType)),
          mistakeText: Value(_blankToNull(mistakeText)),
          correctionActionType: Value(_blankToNull(correctionActionType)),
          correctionActionText: Value(_blankToNull(correctionActionText)),
          correctionStatus: Value(correctionStatus),
          correctionTarget: Value(correctionTarget),
          correctionCompletedCount: Value(correctionCompletedCount),
          correctionCompletedAt: Value(
            correctionStatus == 'done'
                ? existing.correctionCompletedAt ?? now
                : null,
          ),
          triggerReason: Value(_blankToNull(triggerReason)),
          note: Value(_blankToNull(note)),
          preventionPlan: Value(_blankToNull(preventionPlan)),
          extraPrivateNote: Value(_blankToNull(extraPrivateNote)),
          syncStatus: Value(syncIdentity.syncStatus),
          updatedAt: Value(now),
          version: Value(existing.version + 1),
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

const _dailyReflectionType = 'daily_reflection';
const _selfCorrectionReflectionType = 'self_correction';

/// Absent (keep the stored value) when [value] is null, else the trimmed
/// value with blanks stored as null.
Value<String?> _keepUnlessPassed(String? value) =>
    value == null ? const Value.absent() : Value(_blankToNull(value));
