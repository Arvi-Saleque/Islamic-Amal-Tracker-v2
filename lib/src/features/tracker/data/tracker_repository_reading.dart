part of 'tracker_repository.dart';

extension TrackerRepositoryReadingExtension on TrackerRepository {
  /// Non-deleted reading logs from [from] to [to] (calendar days, both
  /// included; the amal challenge's days).
  Stream<List<ReadingLog>> watchReadingLogsBetween(DateTime from, DateTime to) {
    final query = _database.select(_database.readingLogs)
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

  Stream<List<ReadingLog>> watchReadingLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.readingLogs)
      ..where(
        (log) => log.logDate.equalsValue(logDate) & log.deletedAt.isNull(),
      );

    return query.watch();
  }

  Future<void> setReadingProgress({
    required String trackerItemId,
    required DateTime date,
    required ReadingType readingType,
    required double completedValue,
    required ReadingUnit unit,
    double? targetValue,
    bool clearTargetValue = false,
    String? sourceName,
    String? startReference,
    String? endReference,
    int? durationMinutes,
    String? note,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
    RoutineTimeKey? routineSlot,
  }) async {
    _requireEditableLogDate(date);
    final logDate = AppDateUtils.dateOnly(date);
    final snapshot = await loadTrackerLogSnapshot(
      _database,
      trackerItemId,
      expectedSection: TrackerSection.reading.value,
    );
    final syncIdentity = await _syncIdentity();
    final safeCompletedValue = completedValue < 0 ? 0.0 : completedValue;
    final effectiveTargetValue = clearTargetValue
        ? snapshot.targetValue
        : (targetValue ?? snapshot.targetValue);

    await _syncTransaction.runSyncWrite(() async {
      final now = DateTime.now().toUtc();
      final resolvedActionAt = actionAt ?? now;
      final existing =
          await (_database.select(_database.readingLogs)..where(
                // A deleted log of the day is reused: inserting a second one
                // breaks the (item, day) unique key.
                (log) =>
                    log.trackerItemId.equals(trackerItemId) &
                    log.logDate.equalsValue(logDate),
              ))
              .getSingleOrNull();

      if (existing == null) {
        final logId = _idGenerator.newId();
        final remoteId = const Uuid().v4();

        String? sessionValuesJsonValue;
        if (routineSlot != null && safeCompletedValue > 0) {
          sessionValuesJsonValue = jsonEncode({
            routineSlot.value: safeCompletedValue,
          });
        }

        await _database
            .into(_database.readingLogs)
            .insert(
              ReadingLogsCompanion.insert(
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
                snapshotTargetValue: Value(effectiveTargetValue),
                snapshotUnit: Value(unit.value),
                snapshotItemIconKey: Value(snapshot.iconKey),
                snapshotItemColorToken: Value(snapshot.colorToken),
                itemTitleSnapshot: Value(snapshot.itemTitle),
                categoryNameSnapshot: Value(snapshot.categoryName),
                iconKeySnapshot: Value(snapshot.iconKey),
                colorTokenSnapshot: Value(snapshot.colorToken),
                targetValueSnapshot: Value(effectiveTargetValue),
                unitSnapshot: Value(unit.value),
                trackerTypeSnapshot: Value(snapshot.trackerType),
                loggedAt: Value(now),
                completedAt: Value(
                  _isCompletedValue(
                        completedValue: safeCompletedValue,
                        targetValue: effectiveTargetValue,
                      )
                      ? now
                      : null,
                ),
                readingType: Value(readingType.value),
                targetValue: Value(clearTargetValue ? null : targetValue),
                completedValue: Value(safeCompletedValue),
                unit: Value(unit.value),
                sourceName: Value(_blankToNull(sourceName)),
                startReference: Value(_blankToNull(startReference)),
                endReference: Value(_blankToNull(endReference)),
                durationMinutes: Value(durationMinutes),
                sessionValuesJson: Value(sessionValuesJsonValue),
                note: Value(_blankToNull(note)),
                syncStatus: Value(syncIdentity.syncStatus),
                createdAt: Value(now),
                updatedAt: Value(now),
                version: const Value(1),
                sourceDeviceId: Value(syncIdentity.deviceId),
              ),
            );

        final inserted = (await _getReadingLog(logId))!;
        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueReadingLogUpsert(inserted, baseVersion: 0);
        }
        await _recordReadingProgressChange(
          snapshot: snapshot,
          trackerItemId: trackerItemId,
          source: source,
          actionAt: resolvedActionAt,
          valueBefore: 0,
          valueAfter: safeCompletedValue,
          targetValue: effectiveTargetValue,
        );
        return;
      }

      final previousVersion = existing.version;
      final newVersion = previousVersion + 1;

      String? updatedSessionValuesJson;
      final delta = safeCompletedValue - existing.completedValue;

      if (routineSlot != null && delta != 0) {
        Map<String, dynamic> valsMap = {};
        if (existing.sessionValuesJson != null &&
            existing.sessionValuesJson!.isNotEmpty) {
          try {
            valsMap = jsonDecode(existing.sessionValuesJson!);
          } catch (_) {}
        }
        final currentSlotVal =
            (valsMap[routineSlot.value] as num?)?.toDouble() ?? 0.0;
        final nextVal = currentSlotVal + delta;
        valsMap[routineSlot.value] = nextVal < 0 ? 0.0 : nextVal;
        updatedSessionValuesJson = jsonEncode(valsMap);
      } else {
        updatedSessionValuesJson = existing.sessionValuesJson;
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
          snapshotTargetValue: Value(effectiveTargetValue),
          snapshotUnit: Value(unit.value),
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
          targetValueSnapshot: Value(effectiveTargetValue),
          unitSnapshot: Value(unit.value),
          trackerTypeSnapshot: _snapshotValueIfMissing(
            existing.trackerTypeSnapshot,
            snapshot.trackerType,
          ),
          loggedAt: _snapshotValueIfMissing(existing.loggedAt, now),
          completedAt: Value(
            _isCompletedValue(
                  completedValue: safeCompletedValue,
                  targetValue: effectiveTargetValue,
                )
                ? existing.completedAt ?? now
                : null,
          ),
          readingType: Value(readingType.value),
          targetValue: Value(clearTargetValue ? null : targetValue),
          completedValue: Value(safeCompletedValue),
          unit: Value(unit.value),
          sourceName: Value(_blankToNull(sourceName)),
          startReference: Value(_blankToNull(startReference)),
          endReference: Value(_blankToNull(endReference)),
          durationMinutes: Value(durationMinutes),
          sessionValuesJson: Value(updatedSessionValuesJson),
          note: Value(_blankToNull(note)),
          syncStatus: Value(syncIdentity.syncStatus),
          updatedAt: Value(now),
          deletedAt: const Value(null),
          version: Value(newVersion),
          sourceDeviceId: Value(syncIdentity.deviceId),
        ),
      );

      final updated = (await _getReadingLog(existing.id))!;
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueReadingLogUpsert(
          updated,
          baseVersion: _baseVersionForLocalSyncRow(existing),
        );
      }
      await _recordReadingProgressChange(
        snapshot: snapshot,
        trackerItemId: trackerItemId,
        source: source,
        actionAt: resolvedActionAt,
        valueBefore: existing.completedValue,
        valueAfter: safeCompletedValue,
        targetValue: effectiveTargetValue,
      );
    });
  }

  Future<void> _recordReadingProgressChange({
    required TrackerLogSnapshot snapshot,
    required String trackerItemId,
    required SmartEventSource source,
    required DateTime actionAt,
    required double valueBefore,
    required double valueAfter,
    required double? targetValue,
  }) async {
    if (valueBefore == valueAfter) return;

    await _recordTrackerAction(
      snapshot: snapshot,
      itemType: SmartItemType.reading,
      trackerItemId: trackerItemId,
      actionType: valueAfter > valueBefore
          ? SmartActionType.incremented
          : SmartActionType.decremented,
      source: source,
      actionAt: actionAt,
      valueDelta: valueAfter - valueBefore,
      valueBefore: valueBefore,
      valueAfter: valueAfter,
    );

    if (!_isCompletedValue(
          completedValue: valueBefore,
          targetValue: targetValue,
        ) &&
        _isCompletedValue(
          completedValue: valueAfter,
          targetValue: targetValue,
        )) {
      await _recordTrackerAction(
        snapshot: snapshot,
        itemType: SmartItemType.reading,
        trackerItemId: trackerItemId,
        actionType: SmartActionType.completed,
        source: source,
        actionAt: actionAt,
        valueDelta: valueAfter - valueBefore,
        valueBefore: valueBefore,
        valueAfter: valueAfter,
      );
    }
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
