part of 'tracker_repository.dart';

extension TrackerRepositoryDailyAmalExtension on TrackerRepository {
  /// The day's amal ticks. Routine habits are left out (they are ticked in
  /// the same table); the routine reads them with [watchRoutineTickLogsForDate].
  Stream<List<DailyAmalLog>> watchDailyAmalLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.dailyAmalLogs)
      ..where(
        (log) =>
            log.logDate.equalsValue(logDate) &
            log.deletedAt.isNull() &
            notRoutineHabitItem(_database, log.trackerItemId),
      );

    return query.watch();
  }

  /// Non-deleted amal ticks from [from] to [to] (calendar days, both
  /// included; the amal challenge's days).
  Stream<List<DailyAmalLog>> watchDailyAmalLogsBetween(
    DateTime from,
    DateTime to,
  ) {
    final query = _database.select(_database.dailyAmalLogs)
      ..where(
        (log) =>
            log.logDate.isBiggerOrEqualCalendarDayValue(
              AppDateUtils.dateOnly(from),
            ) &
            log.logDate.isSmallerOrEqualCalendarDayValue(
              AppDateUtils.dateOnly(to),
            ) &
            log.deletedAt.isNull(),
      );
    return query.watch();
  }

  /// The day's ticks of amal and routine habits (the routine page and the
  /// routine widget).
  Stream<List<DailyAmalLog>> watchRoutineTickLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.dailyAmalLogs)
      ..where(
        (log) => log.logDate.equalsValue(logDate) & log.deletedAt.isNull(),
      );

    return query.watch();
  }

  Future<void> setDailyAmalCompletion({
    required String trackerItemId,
    required DateTime date,
    required bool isCompleted,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    await setDailyAmalProgress(
      trackerItemId: trackerItemId,
      date: date,
      completedValue: isCompleted ? 1.0 : 0.0,
      source: source,
      actionAt: actionAt,
    );
  }

  Future<void> setDailyAmalProgress({
    required String trackerItemId,
    required DateTime date,
    required double completedValue,
    double? targetValue,
    String? unit,
    String? note,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    _requireEditableLogDate(date);
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now().toUtc();
    final syncIdentity = await _syncIdentity();
    final safeCompletedValue = completedValue < 0 ? 0.0 : completedValue;
    final normalizedNote = _blankToNull(note);
    final resolvedActionAt = actionAt ?? now;
    late TrackerLogSnapshot snapshot;
    DailyAmalLog? existing;
    late bool isCompleted;

    await _syncTransaction.runSyncWrite(() async {
      snapshot = await loadTrackerLogSnapshot(
        _database,
        trackerItemId,
        expectedSection: TrackerSection.dailyAmal.value,
      );
      final effectiveTargetValue = targetValue ?? snapshot.targetValue;
      final effectiveUnit = unit ?? snapshot.unit;
      isCompleted = effectiveTargetValue != null && effectiveTargetValue > 0
          ? safeCompletedValue >= effectiveTargetValue
          : safeCompletedValue > 0;
      existing = await _getDailyAmalLog(
        trackerItemId: trackerItemId,
        logDate: logDate,
      );

      if (existing == null) {
        await _database
            .into(_database.dailyAmalLogs)
            .insert(
              DailyAmalLogsCompanion.insert(
                id: _idGenerator.newId(),
                userId: Value(snapshot.userId),
                trackerItemId: trackerItemId,
                logDate: logDate,
                snapshotItemTitle: Value(snapshot.itemTitle),
                snapshotItemDescription: Value(snapshot.itemDescription),
                snapshotItemCategoryId: Value(snapshot.categoryId),
                snapshotItemCategoryName: Value(snapshot.categoryName),
                snapshotCategoryIconKey: Value(snapshot.categoryIconKey),
                snapshotCategoryColorToken: Value(snapshot.categoryColorToken),
                snapshotTrackerType: Value(snapshot.trackerType),
                snapshotTargetValue: Value(effectiveTargetValue),
                snapshotUnit: Value(effectiveUnit),
                snapshotItemIconKey: Value(snapshot.iconKey),
                snapshotItemColorToken: Value(snapshot.colorToken),
                completedValue: Value(safeCompletedValue),
                targetValueSnapshot: Value(effectiveTargetValue),
                unitSnapshot: Value(effectiveUnit),
                trackerTypeSnapshot: Value(snapshot.trackerType),
                itemTitleSnapshot: Value(snapshot.itemTitle),
                categoryNameSnapshot: Value(snapshot.categoryName),
                iconKeySnapshot: Value(snapshot.iconKey),
                colorTokenSnapshot: Value(snapshot.colorToken),
                loggedAt: Value(now),
                completedAt: Value(isCompleted ? now : null),
                isCompleted: Value(isCompleted),
                note: Value(normalizedNote),
                syncStatus: Value(syncIdentity.syncStatus),
                createdAt: Value(now),
                updatedAt: Value(now),
                sourceDeviceId: Value(syncIdentity.deviceId),
              ),
            );
        final created =
            await _getDailyAmalLog(
              trackerItemId: trackerItemId,
              logDate: logDate,
            ) ??
            (throw StateError('Inserted daily amal log was not found.'));
        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueDailyAmalLogUpsert(created, baseVersion: 0);
        }
        return;
      }

      await (_database.update(
        _database.dailyAmalLogs,
      )..where((log) => log.id.equals(existing!.id))).write(
        DailyAmalLogsCompanion(
          snapshotItemTitle: _snapshotValueIfMissing(
            existing!.snapshotItemTitle,
            snapshot.itemTitle,
          ),
          snapshotItemDescription: _snapshotValueIfMissing(
            existing!.snapshotItemDescription,
            snapshot.itemDescription,
          ),
          snapshotItemCategoryId: _snapshotValueIfMissing(
            existing!.snapshotItemCategoryId,
            snapshot.categoryId,
          ),
          snapshotItemCategoryName: _snapshotValueIfMissing(
            existing!.snapshotItemCategoryName,
            snapshot.categoryName,
          ),
          snapshotCategoryIconKey: _snapshotValueIfMissing(
            existing!.snapshotCategoryIconKey,
            snapshot.categoryIconKey,
          ),
          snapshotCategoryColorToken: _snapshotValueIfMissing(
            existing!.snapshotCategoryColorToken,
            snapshot.categoryColorToken,
          ),
          snapshotTrackerType: _snapshotValueIfMissing(
            existing!.snapshotTrackerType,
            snapshot.trackerType,
          ),
          snapshotTargetValue: Value(effectiveTargetValue),
          snapshotUnit: Value(effectiveUnit),
          snapshotItemIconKey: _snapshotValueIfMissing(
            existing!.snapshotItemIconKey,
            snapshot.iconKey,
          ),
          snapshotItemColorToken: _snapshotValueIfMissing(
            existing!.snapshotItemColorToken,
            snapshot.colorToken,
          ),
          completedValue: Value(safeCompletedValue),
          targetValueSnapshot: Value(effectiveTargetValue),
          unitSnapshot: Value(effectiveUnit),
          trackerTypeSnapshot: _snapshotValueIfMissing(
            existing!.trackerTypeSnapshot,
            snapshot.trackerType,
          ),
          itemTitleSnapshot: _snapshotValueIfMissing(
            existing!.itemTitleSnapshot,
            snapshot.itemTitle,
          ),
          categoryNameSnapshot: _snapshotValueIfMissing(
            existing!.categoryNameSnapshot,
            snapshot.categoryName,
          ),
          iconKeySnapshot: _snapshotValueIfMissing(
            existing!.iconKeySnapshot,
            snapshot.iconKey,
          ),
          colorTokenSnapshot: _snapshotValueIfMissing(
            existing!.colorTokenSnapshot,
            snapshot.colorToken,
          ),
          loggedAt: Value(now),
          completedAt: Value(isCompleted ? existing!.completedAt ?? now : null),
          isCompleted: Value(isCompleted),
          note: note == null ? const Value.absent() : Value(normalizedNote),
          syncStatus: Value(syncIdentity.syncStatus),
          updatedAt: Value(now),
          // A deleted log comes back when marked again (it stayed hidden).
          deletedAt: const Value(null),
          version: Value(existing!.version + 1),
          sourceDeviceId: Value(syncIdentity.deviceId),
        ),
      );
      final updated =
          await _getDailyAmalLog(
            trackerItemId: trackerItemId,
            logDate: logDate,
          ) ??
          (throw StateError('Updated daily amal log was not found.'));
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueDailyAmalLogUpsert(
          updated,
          baseVersion: _baseVersionForLocalSyncRow(existing!),
        );
      }
    });

    await _recordDailyAmalCompletionChange(
      snapshot: snapshot,
      trackerItemId: trackerItemId,
      source: source,
      actionAt: resolvedActionAt,
      valueBefore: existing?.completedValue ?? 0,
      valueAfter: safeCompletedValue,
      wasCompleted: existing?.isCompleted ?? false,
      isCompleted: isCompleted,
    );
  }

  Future<void> _recordDailyAmalCompletionChange({
    required TrackerLogSnapshot snapshot,
    required String trackerItemId,
    required SmartEventSource source,
    required DateTime actionAt,
    required double valueBefore,
    required double valueAfter,
    required bool wasCompleted,
    required bool isCompleted,
  }) {
    if (wasCompleted == isCompleted) return Future.value();
    // Habits are not amal: no smart events (they feed insights and stats).
    if (snapshot.isHabit) return Future.value();
    return _recordTrackerAction(
      snapshot: snapshot,
      itemType: SmartItemType.amal,
      trackerItemId: trackerItemId,
      actionType: isCompleted
          ? SmartActionType.completed
          : SmartActionType.uncompleted,
      source: source,
      actionAt: actionAt,
      valueDelta: valueAfter - valueBefore,
      valueBefore: valueBefore,
      valueAfter: valueAfter,
    );
  }
}
