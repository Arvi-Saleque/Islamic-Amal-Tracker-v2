part of 'tracker_repository.dart';

extension TrackerRepositoryDhikrExtension on TrackerRepository {
  Stream<List<DhikrLog>> watchDhikrLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.dhikrLogs)
      ..where(
        (log) => log.logDate.equalsValue(logDate) & log.deletedAt.isNull(),
      );

    return query.watch();
  }

  Future<void> addDhikrCount({
    required String trackerItemId,
    required DateTime date,
    required int amount,
    int? targetCount,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
    RoutineTimeKey? routineSlot,
  }) async {
    _requireEditableLogDate(date);
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();
    final snapshot = await loadTrackerLogSnapshot(
      _database,
      trackerItemId,
      expectedSection: TrackerSection.dhikr.value,
    );
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final existing =
          await (_database.select(_database.dhikrLogs)..where(
                (log) =>
                    log.trackerItemId.equals(trackerItemId) &
                    log.logDate.equalsValue(logDate),
              ))
              .getSingleOrNull();
      final resolvedTargetCount =
          targetCount ??
          defaultDhikrTargetCount(
            logDate: logDate,
            today: AppDateUtils.dateOnly(now),
            itemTarget: snapshot.targetValue,
            logTarget: existing?.targetCount,
          );

      if (existing == null) {
        final remoteId = const Uuid().v4();
        final logId = _idGenerator.newId();
        int insertedCompletedCount = amount < 0 ? 0 : amount;
        if (resolvedTargetCount != null &&
            resolvedTargetCount > 0 &&
            insertedCompletedCount > resolvedTargetCount) {
          insertedCompletedCount = resolvedTargetCount;
        }
        final resolvedActionAt = actionAt ?? now;

        final appliedDelta = insertedCompletedCount;

        String? sessionCountsJsonValue;
        if (routineSlot != null && appliedDelta > 0) {
          sessionCountsJsonValue = jsonEncode({
            routineSlot.value: appliedDelta,
          });
        }

        final newLog = DhikrLogsCompanion.insert(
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
          unitSnapshot: Value(snapshot.unit ?? 'times'),
          trackerTypeSnapshot: Value(snapshot.trackerType),
          loggedAt: Value(now),
          completedAt: Value(
            _isCompletedCount(
                  completedCount: insertedCompletedCount,
                  targetCount: resolvedTargetCount,
                )
                ? now
                : null,
          ),
          targetCount: Value(resolvedTargetCount),
          completedCount: Value(insertedCompletedCount),
          sessionCount: Value(appliedDelta > 0 ? 1 : 0),
          sessionCountsJson: Value(sessionCountsJsonValue),
          syncStatus: Value(syncIdentity.syncStatus),
          createdAt: Value(now),
          updatedAt: Value(now),
          version: const Value(1),
          sourceDeviceId: Value(syncIdentity.deviceId),
        );

        await _database.into(_database.dhikrLogs).insert(newLog);

        final mappedLog = DhikrLog(
          id: logId,
          remoteId: remoteId,
          userId: null,
          trackerItemId: trackerItemId,
          logDate: logDate,
          snapshotItemTitle: snapshot.itemTitle,
          snapshotItemDescription: snapshot.itemDescription,
          snapshotItemCategoryId: snapshot.categoryId,
          snapshotItemCategoryName: snapshot.categoryName,
          snapshotCategoryIconKey: snapshot.categoryIconKey,
          snapshotCategoryColorToken: snapshot.categoryColorToken,
          snapshotTrackerType: snapshot.trackerType,
          snapshotTargetValue: snapshot.targetValue,
          snapshotUnit: snapshot.unit,
          snapshotItemIconKey: snapshot.iconKey,
          snapshotItemColorToken: snapshot.colorToken,
          itemTitleSnapshot: snapshot.itemTitle,
          categoryNameSnapshot: snapshot.categoryName,
          iconKeySnapshot: snapshot.iconKey,
          colorTokenSnapshot: snapshot.colorToken,
          unitSnapshot: snapshot.unit ?? 'times',
          trackerTypeSnapshot: snapshot.trackerType,
          loggedAt: now,
          completedAt:
              _isCompletedCount(
                completedCount: insertedCompletedCount,
                targetCount: resolvedTargetCount,
              )
              ? now
              : null,
          targetCount: resolvedTargetCount,
          completedCount: insertedCompletedCount,
          sessionCount: appliedDelta > 0 ? 1 : 0,
          sessionCountsJson: sessionCountsJsonValue,
          syncStatus: syncIdentity.syncStatus,
          createdAt: now,
          updatedAt: now,
          version: 1,
          sourceDeviceId: syncIdentity.deviceId,
        );

        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueDhikrLogUpsert(mappedLog, baseVersion: 0);
        }

        await _recordDhikrCountChange(
          snapshot: snapshot,
          trackerItemId: trackerItemId,
          source: source,
          actionAt: resolvedActionAt,
          valueBefore: 0,
          valueAfter: insertedCompletedCount,
          targetCount: resolvedTargetCount,
        );
      } else {
        int effectiveAmount = amount;
        Map<String, dynamic> countsMap = {};
        if (routineSlot != null) {
          if (existing.sessionCountsJson != null &&
              existing.sessionCountsJson!.isNotEmpty) {
            try {
              countsMap = jsonDecode(existing.sessionCountsJson!);
            } catch (_) {}
          }
          if (effectiveAmount < 0) {
            final currentSlotCount =
                (countsMap[routineSlot.value] as num?)?.toInt() ?? 0;
            if (currentSlotCount + effectiveAmount < 0) {
              effectiveAmount = -currentSlotCount;
            }
          }
        }

        final nextCount = existing.completedCount + effectiveAmount;
        final effectiveTargetCount = resolvedTargetCount;
        int safeNextCount = nextCount < 0 ? 0 : nextCount;
        // Adding stops at the target, but never takes away what is already
        // counted (e.g. 50 before the target was lowered to 33).
        if (effectiveAmount > 0 &&
            effectiveTargetCount != null &&
            effectiveTargetCount > 0) {
          final cap = existing.completedCount > effectiveTargetCount
              ? existing.completedCount
              : effectiveTargetCount;
          if (safeNextCount > cap) safeNextCount = cap;
        }
        final previousVersion = existing.version;
        final newVersion = previousVersion + 1;
        final resolvedActionAt = actionAt ?? now;

        final appliedDelta = safeNextCount - existing.completedCount;

        String? updatedSessionCountsJson;
        if (routineSlot != null) {
          final currentSlotCount =
              (countsMap[routineSlot.value] as num?)?.toInt() ?? 0;

          final nextSlotCount = currentSlotCount + appliedDelta;

          if (nextSlotCount <= 0) {
            countsMap.remove(routineSlot.value);
          } else {
            countsMap[routineSlot.value] = nextSlotCount;
          }

          updatedSessionCountsJson = countsMap.isEmpty
              ? null
              : jsonEncode(countsMap);
        } else {
          updatedSessionCountsJson = existing.sessionCountsJson;
        }

        if (appliedDelta == 0 &&
            effectiveTargetCount == existing.targetCount &&
            updatedSessionCountsJson == existing.sessionCountsJson) {
          return;
        }

        final updatedCompanion = DhikrLogsCompanion(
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
            appliedDelta > 0
                ? existing.sessionCount + 1
                : existing.sessionCount,
          ),
          sessionCountsJson: Value(updatedSessionCountsJson),
          syncStatus: Value(syncIdentity.syncStatus),
          updatedAt: Value(now),
          // A log deleted (e.g. by a sync) comes back when counted again;
          // left deleted, the new count was saved but never shown.
          deletedAt: const Value(null),
          version: Value(newVersion),
          sourceDeviceId: Value(syncIdentity.deviceId),
        );

        await (_database.update(
          _database.dhikrLogs,
        )..where((log) => log.id.equals(existing.id))).write(updatedCompanion);

        final mappedLog = DhikrLog(
          id: existing.id,
          remoteId: existing.remoteId,
          userId: existing.userId,
          trackerItemId: existing.trackerItemId,
          logDate: existing.logDate,
          snapshotItemTitle: existing.snapshotItemTitle ?? snapshot.itemTitle,
          snapshotItemDescription:
              existing.snapshotItemDescription ?? snapshot.itemDescription,
          snapshotItemCategoryId:
              existing.snapshotItemCategoryId ?? snapshot.categoryId,
          snapshotItemCategoryName:
              existing.snapshotItemCategoryName ?? snapshot.categoryName,
          snapshotCategoryIconKey:
              existing.snapshotCategoryIconKey ?? snapshot.categoryIconKey,
          snapshotCategoryColorToken:
              existing.snapshotCategoryColorToken ??
              snapshot.categoryColorToken,
          snapshotTrackerType:
              existing.snapshotTrackerType ?? snapshot.trackerType,
          snapshotTargetValue:
              existing.snapshotTargetValue ?? snapshot.targetValue,
          snapshotUnit: existing.snapshotUnit ?? snapshot.unit,
          snapshotItemIconKey: existing.snapshotItemIconKey ?? snapshot.iconKey,
          snapshotItemColorToken:
              existing.snapshotItemColorToken ?? snapshot.colorToken,
          itemTitleSnapshot: existing.itemTitleSnapshot ?? snapshot.itemTitle,
          categoryNameSnapshot:
              existing.categoryNameSnapshot ?? snapshot.categoryName,
          iconKeySnapshot: existing.iconKeySnapshot ?? snapshot.iconKey,
          colorTokenSnapshot:
              existing.colorTokenSnapshot ?? snapshot.colorToken,
          unitSnapshot: existing.unitSnapshot ?? snapshot.unit ?? 'times',
          trackerTypeSnapshot:
              existing.trackerTypeSnapshot ?? snapshot.trackerType,
          loggedAt: existing.loggedAt ?? now,
          completedAt:
              _isCompletedCount(
                completedCount: safeNextCount,
                targetCount: effectiveTargetCount,
              )
              ? existing.completedAt ?? now
              : null,
          targetCount: effectiveTargetCount,
          completedCount: safeNextCount,
          sessionCount: appliedDelta > 0
              ? existing.sessionCount + 1
              : existing.sessionCount,
          sessionCountsJson: updatedSessionCountsJson,
          syncStatus: syncIdentity.syncStatus,
          createdAt: existing.createdAt,
          updatedAt: now,
          version: newVersion,
          sourceDeviceId: syncIdentity.deviceId,
        );

        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueDhikrLogUpsert(
            mappedLog,
            baseVersion: _baseVersionForLocalSyncRow(existing),
          );
        }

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
    });
  }

  Future<void> setDhikrCount({
    required String trackerItemId,
    required DateTime date,
    required int completedCount,
    int? targetCount,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
    RoutineTimeKey? routineSlot,
  }) async {
    _requireEditableLogDate(date);
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();
    final snapshot = await loadTrackerLogSnapshot(
      _database,
      trackerItemId,
      expectedSection: TrackerSection.dhikr.value,
    );
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final existing =
          await (_database.select(_database.dhikrLogs)..where(
                (log) =>
                    log.trackerItemId.equals(trackerItemId) &
                    log.logDate.equalsValue(logDate),
              ))
              .getSingleOrNull();
      final effectiveTargetCount = targetCount ?? existing?.targetCount;
      var safeCompletedCount = completedCount < 0 ? 0 : completedCount;
      if (effectiveTargetCount != null &&
          effectiveTargetCount > 0 &&
          safeCompletedCount > effectiveTargetCount) {
        safeCompletedCount = effectiveTargetCount;
      }
      final resolvedActionAt = actionAt ?? now;

      if (existing == null) {
        final remoteId = const Uuid().v4();
        final logId = _idGenerator.newId();

        String? sessionCountsJsonValue;
        if (routineSlot != null && safeCompletedCount > 0) {
          sessionCountsJsonValue = jsonEncode({
            routineSlot.value: safeCompletedCount,
          });
        }

        final newLog = DhikrLogsCompanion.insert(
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
          sessionCountsJson: Value(sessionCountsJsonValue),
          syncStatus: Value(syncIdentity.syncStatus),
          createdAt: Value(now),
          updatedAt: Value(now),
          version: const Value(1),
          sourceDeviceId: Value(syncIdentity.deviceId),
        );

        await _database.into(_database.dhikrLogs).insert(newLog);

        final mappedLog = DhikrLog(
          id: logId,
          remoteId: remoteId,
          userId: null,
          trackerItemId: trackerItemId,
          logDate: logDate,
          snapshotItemTitle: snapshot.itemTitle,
          snapshotItemDescription: snapshot.itemDescription,
          snapshotItemCategoryId: snapshot.categoryId,
          snapshotItemCategoryName: snapshot.categoryName,
          snapshotCategoryIconKey: snapshot.categoryIconKey,
          snapshotCategoryColorToken: snapshot.categoryColorToken,
          snapshotTrackerType: snapshot.trackerType,
          snapshotTargetValue: snapshot.targetValue,
          snapshotUnit: snapshot.unit,
          snapshotItemIconKey: snapshot.iconKey,
          snapshotItemColorToken: snapshot.colorToken,
          itemTitleSnapshot: snapshot.itemTitle,
          categoryNameSnapshot: snapshot.categoryName,
          iconKeySnapshot: snapshot.iconKey,
          colorTokenSnapshot: snapshot.colorToken,
          unitSnapshot: snapshot.unit ?? 'times',
          trackerTypeSnapshot: snapshot.trackerType,
          loggedAt: now,
          completedAt:
              _isCompletedCount(
                completedCount: safeCompletedCount,
                targetCount: targetCount,
              )
              ? now
              : null,
          targetCount: targetCount,
          completedCount: safeCompletedCount,
          sessionCount: safeCompletedCount > 0 ? 1 : 0,
          sessionCountsJson: sessionCountsJsonValue,
          syncStatus: syncIdentity.syncStatus,
          createdAt: now,
          updatedAt: now,
          version: 1,
          sourceDeviceId: syncIdentity.deviceId,
        );

        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueDhikrLogUpsert(mappedLog, baseVersion: 0);
        }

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
      } else {
        final previousVersion = existing.version;
        final newVersion = previousVersion + 1;

        String? updatedSessionCountsJson;
        if (safeCompletedCount == 0) {
          updatedSessionCountsJson = null;
        } else if (routineSlot != null) {
          Map<String, dynamic> countsMap = {};
          if (existing.sessionCountsJson != null &&
              existing.sessionCountsJson!.isNotEmpty) {
            try {
              countsMap = jsonDecode(existing.sessionCountsJson!);
            } catch (_) {}
          }
          countsMap[routineSlot.value] = safeCompletedCount;
          updatedSessionCountsJson = jsonEncode(countsMap);
        } else {
          updatedSessionCountsJson = existing.sessionCountsJson;
        }

        if (safeCompletedCount == existing.completedCount &&
            (targetCount ?? existing.targetCount) == existing.targetCount &&
            updatedSessionCountsJson == existing.sessionCountsJson) {
          return;
        }

        final updatedCompanion = DhikrLogsCompanion(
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
          sessionCount: Value(
            safeCompletedCount == 0 ? 0 : existing.sessionCount,
          ),
          sessionCountsJson: Value(updatedSessionCountsJson),
          syncStatus: Value(syncIdentity.syncStatus),
          updatedAt: Value(now),
          // A log deleted (e.g. by a sync) comes back when counted again;
          // left deleted, the new count was saved but never shown.
          deletedAt: const Value(null),
          version: Value(newVersion),
          sourceDeviceId: Value(syncIdentity.deviceId),
        );

        await (_database.update(
          _database.dhikrLogs,
        )..where((log) => log.id.equals(existing.id))).write(updatedCompanion);

        final mappedLog = DhikrLog(
          id: existing.id,
          remoteId: existing.remoteId,
          userId: existing.userId,
          trackerItemId: existing.trackerItemId,
          logDate: existing.logDate,
          snapshotItemTitle: existing.snapshotItemTitle ?? snapshot.itemTitle,
          snapshotItemDescription:
              existing.snapshotItemDescription ?? snapshot.itemDescription,
          snapshotItemCategoryId:
              existing.snapshotItemCategoryId ?? snapshot.categoryId,
          snapshotItemCategoryName:
              existing.snapshotItemCategoryName ?? snapshot.categoryName,
          snapshotCategoryIconKey:
              existing.snapshotCategoryIconKey ?? snapshot.categoryIconKey,
          snapshotCategoryColorToken:
              existing.snapshotCategoryColorToken ??
              snapshot.categoryColorToken,
          snapshotTrackerType:
              existing.snapshotTrackerType ?? snapshot.trackerType,
          snapshotTargetValue:
              existing.snapshotTargetValue ?? snapshot.targetValue,
          snapshotUnit: existing.snapshotUnit ?? snapshot.unit,
          snapshotItemIconKey: existing.snapshotItemIconKey ?? snapshot.iconKey,
          snapshotItemColorToken:
              existing.snapshotItemColorToken ?? snapshot.colorToken,
          itemTitleSnapshot: existing.itemTitleSnapshot ?? snapshot.itemTitle,
          categoryNameSnapshot:
              existing.categoryNameSnapshot ?? snapshot.categoryName,
          iconKeySnapshot: existing.iconKeySnapshot ?? snapshot.iconKey,
          colorTokenSnapshot:
              existing.colorTokenSnapshot ?? snapshot.colorToken,
          unitSnapshot: existing.unitSnapshot ?? snapshot.unit ?? 'times',
          trackerTypeSnapshot:
              existing.trackerTypeSnapshot ?? snapshot.trackerType,
          loggedAt: existing.loggedAt ?? now,
          completedAt:
              _isCompletedCount(
                completedCount: safeCompletedCount,
                targetCount: targetCount ?? existing.targetCount,
              )
              ? existing.completedAt ?? now
              : null,
          targetCount: targetCount ?? existing.targetCount,
          completedCount: safeCompletedCount,
          sessionCount: safeCompletedCount == 0 ? 0 : existing.sessionCount,
          sessionCountsJson: updatedSessionCountsJson,
          syncStatus: syncIdentity.syncStatus,
          createdAt: existing.createdAt,
          updatedAt: now,
          version: newVersion,
          sourceDeviceId: syncIdentity.deviceId,
        );

        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueDhikrLogUpsert(
            mappedLog,
            baseVersion: _baseVersionForLocalSyncRow(existing),
          );
        }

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
    });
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

/// The target a dhikr count is capped at when the caller passes none (home
/// widget, Durood/Istighfar reminder): today the item's current target, as the
/// dhikr screen uses (`dhikrTargetFor`); an earlier day keeps that day's log
/// target. Null means no target.
int? defaultDhikrTargetCount({
  required DateTime logDate,
  required DateTime today,
  required double? itemTarget,
  required int? logTarget,
}) {
  final fromItem = itemTarget == null || itemTarget <= 0
      ? null
      : itemTarget.round();
  if (logDate == today) return fromItem;
  return logTarget ?? fromItem;
}
