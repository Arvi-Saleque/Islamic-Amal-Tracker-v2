part of 'tracker_repository.dart';

extension TrackerRepositoryDhikrExtension on TrackerRepository {
  /// Non-deleted dhikr logs from [from] to [to] (calendar days, both
  /// included).
  Stream<List<DhikrLog>> watchDhikrLogsBetween(DateTime from, DateTime to) {
    final query = _database.select(_database.dhikrLogs)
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

  /// Dhikr items the user removed (archived or deleted); their rows and
  /// logs stay.
  Future<List<TrackerItem>> getRemovedDhikrItems() {
    final query = _database.select(_database.trackerItems)
      ..where(
        (item) =>
            item.section.equals(TrackerSection.dhikr.value) &
            (item.isArchived.equals(true) | item.deletedAt.isNotNull()),
      );
    return query.get();
  }

  Stream<List<DhikrLog>> watchDhikrLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.dhikrLogs)
      ..where(
        (log) => log.logDate.equalsValue(logDate) & log.deletedAt.isNull(),
      );

    return query.watch();
  }

  /// Adds [amount] (may be negative) to the day's count of a dhikr. With
  /// [routineSlot] the count of that routine time changes too.
  ///
  /// The cap (routine review #2, 2026-11-18): in a routine time with its
  /// own target (`slot_targets`) the time's count stops at that target and
  /// the day's count is not capped (the times' targets may add up to more
  /// than the day's); otherwise the day's count stops at the day's target.
  /// The cap is applied to the saved counts inside the write, so fast taps
  /// never pass it (#11).
  ///
  /// Taking away with [routineSlot]: with [limitToSlot] (a time with its
  /// own target, whose counter shows the time's count) at most the time's
  /// count is taken; without it (the counter shows the day's count) the
  /// day's count goes down by [amount] and the time's by as much as it has.
  /// Sets top-level keys of an item's metadata ([values]; a null value
  /// removes the key). Other keys stay. Returns whether it changed.
  Future<bool> setItemMetadataValues(
    String trackerItemId,
    Map<String, Object?> values,
  ) async {
    final item = await _getTrackerItem(trackerItemId);
    if (item == null || item.deletedAt != null) return false;
    final metadata = Map<String, Object?>.of(
      _decodeMetadata(item.metadataJson),
    );
    var changed = false;
    for (final entry in values.entries) {
      if (entry.value == null) {
        if (metadata.containsKey(entry.key)) {
          metadata.remove(entry.key);
          changed = true;
        }
      } else if (metadata[entry.key] != entry.value) {
        metadata[entry.key] = entry.value;
        changed = true;
      }
    }
    if (!changed) return false;
    final metadataJson = metadata.isEmpty ? null : jsonEncode(metadata);
    await _updateTrackerItemAndEnqueue(
      trackerItemId: trackerItemId,
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        metadataJson: Value(metadataJson),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
    return true;
  }

  /// Keeps a Durood/Istighfar dhikr's day target at what its reminders plan
  /// today ([reminderTarget], the reminders × the count per tap; 0 when
  /// they are off), plus its routine times' own targets. A target the user
  /// typed ([dhikrUserDayTargetKey]) wins when it is larger. With the
  /// reminders off, a target this set goes back to the user's, the routine
  /// times', or 100.
  Future<void> applyDhikrReminderTarget(
    String trackerItemId,
    int reminderTarget,
  ) async {
    final item = await _getTrackerItem(trackerItemId);
    if (item == null || item.deletedAt != null) return;
    final metadata = Map<String, Object?>.of(
      _decodeMetadata(item.metadataJson),
    );
    final managed = metadata.containsKey(dhikrReminderTargetKey);
    if (reminderTarget <= 0 && !managed) return;
    final routine = dhikrRoutineTargetSum(item);
    final userValue = metadata[dhikrUserDayTargetKey];
    final user = userValue is num && userValue > 0 ? userValue.round() : null;
    final int dayTarget;
    if (reminderTarget > 0) {
      final planned = routine + reminderTarget;
      dayTarget = user != null && user > planned ? user : planned;
      metadata[dhikrReminderTargetKey] = reminderTarget;
    } else {
      dayTarget = user ?? (routine > 0 ? routine : 100);
      metadata.remove(dhikrReminderTargetKey);
    }
    final metadataJson = metadata.isEmpty ? null : jsonEncode(metadata);
    if (item.targetValue?.round() == dayTarget &&
        item.metadataJson == metadataJson) {
      return;
    }
    await _updateTrackerItemAndEnqueue(
      trackerItemId: trackerItemId,
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        targetValue: Value(dayTarget.toDouble()),
        metadataJson: Value(metadataJson),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
  }

  /// Moves every day's counts of the dhikr [fromItemId] into [intoItemId]
  /// and hides [fromItemId] (archived, not deleted), for a second copy of
  /// the same dhikr (a Durood/Istighfar card the reminder made beside the
  /// user's own, 2026-12-07). A day only [fromItemId] has moves as it is;
  /// a day both have adds up into [intoItemId]'s log, the routine times'
  /// and the reminder's counts too, and [fromItemId]'s log keeps 0. No day
  /// is counted twice, so running it again changes nothing. Past days move
  /// too: it is the same dhikr, not an edit of history. Returns the days
  /// moved.
  Future<int> mergeDhikrItemInto({
    required String fromItemId,
    required String intoItemId,
  }) async {
    if (fromItemId == intoItemId) return 0;
    final into = await _getTrackerItem(intoItemId);
    final from = await _getTrackerItem(fromItemId);
    if (into == null || into.deletedAt != null || from == null) return 0;
    final syncIdentity = await _syncIdentity();
    var moved = 0;
    await _syncTransaction.runSyncWrite(() async {
      final fromLogs =
          await (_database.select(_database.dhikrLogs)..where(
                (log) =>
                    log.trackerItemId.equals(fromItemId) &
                    log.deletedAt.isNull() &
                    log.completedCount.isBiggerThanValue(0),
              ))
              .get();
      for (final log in fromLogs) {
        final now = DateTime.now();
        final target =
            await (_database.select(_database.dhikrLogs)..where(
                  (other) =>
                      other.trackerItemId.equals(intoItemId) &
                      other.logDate.equalsValue(log.logDate),
                ))
                .getSingleOrNull();
        if (target == null) {
          final repointed = log.copyWith(
            trackerItemId: intoItemId,
            syncStatus: syncIdentity.syncStatus,
            updatedAt: now,
            version: log.version + 1,
            sourceDeviceId: Value(syncIdentity.deviceId),
          );
          await (_database.update(_database.dhikrLogs)
                ..where((row) => row.id.equals(log.id)))
              .write(repointed.toCompanion(false));
          if (syncIdentity.shouldEnqueueSync) {
            await _enqueueDhikrLogUpsert(
              repointed,
              baseVersion: _baseVersionForLocalSyncRow(log),
            );
          }
          moved++;
          continue;
        }
        final a = DhikrLogCounts.of(target.deletedAt == null ? target : null);
        final b = DhikrLogCounts.of(log);
        final sessions = {...a.sessionCounts};
        for (final entry in b.sessionCounts.entries) {
          sessions[entry.key] = (sessions[entry.key] ?? 0) + entry.value;
        }
        final completed = a.completedCount + b.completedCount;
        final goal = target.targetCount;
        final done = goal != null && goal > 0 && completed >= goal;
        final merged = target.copyWith(
          completedCount: completed,
          sessionCountsJson: Value(
            sessions.isEmpty ? null : jsonEncode(sessions),
          ),
          sessionCount: target.sessionCount == 0 ? 1 : target.sessionCount,
          completedAt: Value(done ? target.completedAt ?? now : null),
          syncStatus: syncIdentity.syncStatus,
          updatedAt: now,
          deletedAt: const Value(null),
          version: target.version + 1,
          sourceDeviceId: Value(syncIdentity.deviceId),
        );
        final emptied = log.copyWith(
          completedCount: 0,
          sessionCountsJson: const Value(null),
          sessionCount: 0,
          completedAt: const Value(null),
          syncStatus: syncIdentity.syncStatus,
          updatedAt: now,
          version: log.version + 1,
          sourceDeviceId: Value(syncIdentity.deviceId),
        );
        await (_database.update(_database.dhikrLogs)
              ..where((row) => row.id.equals(target.id)))
            .write(merged.toCompanion(false));
        await (_database.update(_database.dhikrLogs)
              ..where((row) => row.id.equals(log.id)))
            .write(emptied.toCompanion(false));
        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueDhikrLogUpsert(
            merged,
            baseVersion: _baseVersionForLocalSyncRow(target),
          );
          await _enqueueDhikrLogUpsert(
            emptied,
            baseVersion: _baseVersionForLocalSyncRow(log),
          );
        }
        moved++;
      }
    });
    if (from.deletedAt == null) {
      await _hideMergedDhikrItem(fromItemId, intoRemoteId: into.remoteId);
    }
    return moved;
  }

  /// Hides a dhikr that went into another: archived, and gone from every
  /// day (deleted as of its own creation, so the Dhikr page, which lists a
  /// day's items by `deleted_at`, shows it on no day; its counts moved).
  /// The row and its logs stay, nothing is erased.
  Future<void> _hideMergedDhikrItem(String itemId, {String? intoRemoteId}) =>
      _updateTrackerItemAndEnqueue(
        trackerItemId: itemId,
        update: (existing, now, syncIdentity) {
          final metadata = Map<String, Object?>.of(
            _decodeMetadata(existing.metadataJson),
          );
          if (intoRemoteId != null) metadata[dhikrMergedIntoKey] = intoRemoteId;
          return existing.copyWith(
            userId: Value(existing.userId ?? syncIdentity.userId),
            isArchived: true,
            reminderEnabled: false,
            metadataJson: Value(jsonEncode(metadata)),
            syncStatus: syncIdentity.syncStatus,
            updatedAt: now,
            deletedAt: Value(existing.createdAt),
            version: existing.version + 1,
            sourceDeviceId: Value(syncIdentity.deviceId),
          );
        },
      );

  /// A dhikr an earlier build merged and only archived (2026-12-08: the
  /// Dhikr page still showed it) is hidden from every day as well.
  Future<void> hideArchivedMergedDhikrItems() async {
    final rows =
        await (_database.select(_database.trackerItems)..where(
              (item) =>
                  item.section.equals(TrackerSection.dhikr.value) &
                  item.isArchived.equals(true) &
                  item.deletedAt.isNull(),
            ))
            .get();
    for (final row in rows) {
      if (_decodeMetadata(row.metadataJson)[dhikrMergedIntoKey] == null) {
        continue;
      }
      await _hideMergedDhikrItem(row.id);
    }
  }

  Future<void> addDhikrCount({
    required String trackerItemId,
    required DateTime date,
    required int amount,
    int? targetCount,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
    RoutineTimeKey? routineSlot,
    bool limitToSlot = true,
    bool fromReminder = false,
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
    final item = await _getTrackerItem(trackerItemId);
    // A Durood/Istighfar reminder's "Recited" is counted in full, never cut
    // by a target (it was really recited), and kept apart from the routine
    // times in its own count ([dhikrReminderBucketKey]).
    final sessionKey = fromReminder
        ? dhikrReminderBucketKey
        : routineSlot?.value;
    // No cap at all: a reminder's "Recited", or a dhikr read as often as
    // one likes (the amal challenge's Istighfar and Durood, [dhikrNoCapKey]).
    final noCap = fromReminder || dhikrHasNoCap(item);
    final slotTarget = routineSlot == null || noCap
        ? 0
        : dhikrRoutineSlotTarget(item, routineSlot);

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
        final insertCap = noCap
            ? null
            : slotTarget > 0
            ? slotTarget
            : resolvedTargetCount;
        if (insertCap != null &&
            insertCap > 0 &&
            insertedCompletedCount > insertCap) {
          insertedCompletedCount = insertCap;
        }
        final resolvedActionAt = actionAt ?? now;

        final appliedDelta = insertedCompletedCount;

        String? sessionCountsJsonValue;
        if (sessionKey != null && appliedDelta > 0) {
          sessionCountsJsonValue = jsonEncode({sessionKey: appliedDelta});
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
        var slotCountBefore = 0;
        if (sessionKey != null) {
          if (existing.sessionCountsJson != null &&
              existing.sessionCountsJson!.isNotEmpty) {
            try {
              countsMap = jsonDecode(existing.sessionCountsJson!);
            } catch (_) {}
          }
          slotCountBefore = (countsMap[sessionKey] as num?)?.toInt() ?? 0;
          if (effectiveAmount < 0 &&
              limitToSlot &&
              slotCountBefore + effectiveAmount < 0) {
            effectiveAmount = -slotCountBefore;
          }
          // The time's own target caps the time's count.
          if (effectiveAmount > 0 && slotTarget > 0) {
            final room = slotTarget - slotCountBefore;
            effectiveAmount = room <= 0
                ? 0
                : (effectiveAmount > room ? room : effectiveAmount);
          }
        }

        final nextCount = existing.completedCount + effectiveAmount;
        final effectiveTargetCount = resolvedTargetCount;
        int safeNextCount = nextCount < 0 ? 0 : nextCount;
        // Adding stops at the day's limit, but never takes away what is
        // already counted (e.g. 50 before the target was lowered to 33).
        // With a time's own target the limit is the day target or, when
        // more, what the times add up to (an older dhikr whose day target
        // is lower than its times); the time was capped above too. Without
        // it, counts made for the whole day plus a time's count went past
        // the day (18/17).
        if (effectiveAmount > 0 &&
            !noCap &&
            effectiveTargetCount != null &&
            effectiveTargetCount > 0) {
          final dayLimit = slotTarget > 0
              ? dhikrDayCountLimit(item, effectiveTargetCount)
              : effectiveTargetCount;
          // A routine time's count is measured without the reminders' own
          // count and target: more "Recited" than planned must not close a
          // routine time that still has room.
          final reminderCount = slotTarget > 0
              ? DhikrLogCounts.of(
                      existing,
                    ).sessionCounts[dhikrReminderBucketKey] ??
                    0
              : 0;
          final reminderTarget = slotTarget > 0
              ? dhikrReminderTargetOf(item)
              : 0;
          final counted = existing.completedCount - reminderCount;
          final limit = dayLimit - reminderTarget;
          final cap = (counted > limit ? counted : limit) + reminderCount;
          if (safeNextCount > cap) safeNextCount = cap;
        }
        final previousVersion = existing.version;
        final newVersion = previousVersion + 1;
        final resolvedActionAt = actionAt ?? now;

        final appliedDelta = safeNextCount - existing.completedCount;

        // A time with its own target and room, stopped only because the day
        // is full of counts made for the day alone (in no time): the time
        // takes those, and the day's count does not grow. Else Maghrib could
        // never count after Fajr 7 + 7 for the day (14/14 with Maghrib 0/7,
        // the owner's video, 2026-12-07). Counts in no time below the day's
        // limit stay where they are (20 for the day + 33 at Fajr = 53/100).
        var absorbed = 0;
        if (sessionKey != null &&
            !fromReminder &&
            slotTarget > 0 &&
            effectiveAmount > appliedDelta &&
            appliedDelta >= 0) {
          var timesSum = 0;
          countsMap.forEach((key, value) {
            if (key != dhikrReminderBucketKey && value is num) {
              timesSum += value.toInt();
            }
          });
          final reminder =
              (countsMap[dhikrReminderBucketKey] as num?)?.toInt() ?? 0;
          final unplaced = existing.completedCount - reminder - timesSum;
          final short = effectiveAmount - appliedDelta;
          if (unplaced > 0) absorbed = unplaced < short ? unplaced : short;
        }

        String? updatedSessionCountsJson;
        if (sessionKey != null) {
          final currentSlotCount = slotCountBefore;
          // Taken from the day's count beyond the time's: the time keeps 0.
          final slotDelta = appliedDelta < -currentSlotCount
              ? -currentSlotCount
              : appliedDelta + absorbed;
          final nextSlotCount = currentSlotCount + slotDelta;

          if (nextSlotCount <= 0) {
            countsMap.remove(sessionKey);
          } else {
            countsMap[sessionKey] = nextSlotCount;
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
    final noCap = dhikrHasNoCap(await _getTrackerItem(trackerItemId));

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
      if (!noCap &&
          effectiveTargetCount != null &&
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

  /// Sets the count of routine time [routineSlot] to [count]; the day's
  /// count goes up or down by as much (routine review #1: the session's
  /// reset of a time with its own target).
  Future<void> setDhikrSlotCount({
    required String trackerItemId,
    required DateTime date,
    required RoutineTimeKey routineSlot,
    required int count,
    int? targetCount,
  }) {
    final safeCount = count < 0 ? 0 : count;
    return _writeDhikrCounts(
      trackerItemId: trackerItemId,
      date: date,
      targetCount: targetCount,
      isReset: safeCount == 0,
      next: (log) {
        final counts = DhikrLogCounts.of(log);
        final before = counts.sessionCounts[routineSlot.value] ?? 0;
        return DhikrLogCounts(
          completedCount: counts.completedCount + safeCount - before,
          sessionCounts: {
            ...counts.sessionCounts,
            routineSlot.value: safeCount,
          },
        );
      },
    );
  }

  /// "✓ করেছিলাম" (the user's rule, 2026-12-07): routine times of a dhikr
  /// that are over, marked done at once. Each time in [targets] (time → its
  /// own target) goes up to its target and the day's count by as much; a
  /// day count that no time holds (left by older versions) is used first,
  /// so the day never counts the same taps twice.
  Future<void> markDhikrTimesDone({
    required String trackerItemId,
    required DateTime date,
    required Map<RoutineTimeKey, int> targets,
    int? targetCount,
  }) {
    return _writeDhikrCounts(
      trackerItemId: trackerItemId,
      date: date,
      targetCount: targetCount,
      next: (log) {
        final counts = DhikrLogCounts.of(log);
        final sessions = {...counts.sessionCounts};
        var timesSum = 0;
        for (final entry in sessions.entries) {
          if (entry.key != dhikrReminderBucketKey) timesSum += entry.value;
        }
        var unplaced =
            counts.completedCount -
            (sessions[dhikrReminderBucketKey] ?? 0) -
            timesSum;
        var completed = counts.completedCount;
        for (final entry in targets.entries) {
          final before = sessions[entry.key.value] ?? 0;
          if (entry.value <= before) continue;
          final added = entry.value - before;
          sessions[entry.key.value] = entry.value;
          final absorbed = unplaced > 0
              ? (unplaced < added ? unplaced : added)
              : 0;
          unplaced -= absorbed;
          completed += added - absorbed;
        }
        return DhikrLogCounts(
          completedCount: completed,
          sessionCounts: sessions,
        );
      },
    );
  }

  /// Puts a dhikr's log back to [counts] (the day's count and every
  /// routine time's): the undo of a reset (routine review #1, #3, #4).
  Future<void> restoreDhikrLog({
    required String trackerItemId,
    required DateTime date,
    required DhikrLogCounts counts,
    int? targetCount,
  }) {
    return _writeDhikrCounts(
      trackerItemId: trackerItemId,
      date: date,
      targetCount: targetCount,
      next: (_) => counts,
    );
  }

  /// Writes the counts [next] gives for the day's log (made when missing),
  /// as they are: no cap.
  Future<void> _writeDhikrCounts({
    required String trackerItemId,
    required DateTime date,
    required DhikrLogCounts Function(DhikrLog? log) next,
    int? targetCount,
    bool isReset = false,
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
      final counts = next(existing);
      final completed = counts.completedCount < 0 ? 0 : counts.completedCount;
      final sessions = {
        for (final entry in counts.sessionCounts.entries)
          if (entry.value > 0) entry.key: entry.value,
      };
      final sessionsJson = sessions.isEmpty ? null : jsonEncode(sessions);
      final target =
          targetCount ??
          existing?.targetCount ??
          defaultDhikrTargetCount(
            logDate: logDate,
            today: AppDateUtils.dateOnly(now),
            itemTarget: snapshot.targetValue,
            logTarget: null,
          );
      final done = _isCompletedCount(
        completedCount: completed,
        targetCount: target,
      );

      if (existing == null) {
        if (completed == 0) return;
        final log = DhikrLog(
          id: _idGenerator.newId(),
          remoteId: const Uuid().v4(),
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
          completedAt: done ? now : null,
          targetCount: target,
          completedCount: completed,
          sessionCount: 1,
          sessionCountsJson: sessionsJson,
          syncStatus: syncIdentity.syncStatus,
          createdAt: now,
          updatedAt: now,
          version: 1,
          sourceDeviceId: syncIdentity.deviceId,
        );
        await _database
            .into(_database.dhikrLogs)
            .insert(log.toCompanion(false));
        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueDhikrLogUpsert(log, baseVersion: 0);
        }
        await _recordDhikrCountChange(
          snapshot: snapshot,
          trackerItemId: trackerItemId,
          source: SmartEventSource.manual,
          actionAt: now,
          valueBefore: 0,
          valueAfter: completed,
          targetCount: target,
        );
        return;
      }

      if (completed == existing.completedCount &&
          sessionsJson == existing.sessionCountsJson &&
          target == existing.targetCount &&
          existing.deletedAt == null) {
        return;
      }
      final updated = existing.copyWith(
        completedCount: completed,
        sessionCountsJson: Value(sessionsJson),
        targetCount: Value(target),
        completedAt: Value(done ? existing.completedAt ?? now : null),
        sessionCount: completed == 0
            ? 0
            : (existing.sessionCount == 0 ? 1 : existing.sessionCount),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        deletedAt: const Value(null),
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );
      await (_database.update(_database.dhikrLogs)
            ..where((log) => log.id.equals(existing.id)))
          .write(updated.toCompanion(false));
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueDhikrLogUpsert(
          updated,
          baseVersion: _baseVersionForLocalSyncRow(existing),
        );
      }
      await _recordDhikrCountChange(
        snapshot: snapshot,
        trackerItemId: trackerItemId,
        source: SmartEventSource.manual,
        actionAt: now,
        valueBefore: existing.completedCount,
        valueAfter: completed,
        targetCount: target,
        isReset: isReset,
      );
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

/// A dhikr log's counts at one moment: the day's count and each routine
/// time's (`session_counts_json`). What "ফিরিয়ে নিন" puts back after a
/// reset (routine review #3).
final class DhikrLogCounts {
  const DhikrLogCounts({
    required this.completedCount,
    this.sessionCounts = const {},
  });

  /// The counts of [log] (none for a missing log).
  factory DhikrLogCounts.of(DhikrLog? log) =>
      DhikrLogCounts.fromJson(log?.completedCount ?? 0, log?.sessionCountsJson);

  /// [completedCount] with the routine times' counts of [sessionCounts]
  /// (a `session_counts_json` value).
  factory DhikrLogCounts.fromJson(int completedCount, String? sessionCounts) {
    final map = <String, int>{};
    if (sessionCounts != null && sessionCounts.isNotEmpty) {
      try {
        final decoded = jsonDecode(sessionCounts);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final value = entry.value;
            if (value is num) map['${entry.key}'] = value.toInt();
          }
        }
      } catch (_) {}
    }
    return DhikrLogCounts(completedCount: completedCount, sessionCounts: map);
  }

  final int completedCount;
  final Map<String, int> sessionCounts;
}

/// Metadata key of [dhikrHasNoCap].
const dhikrNoCapKey = 'no_cap';

/// A dhikr whose count never stops at its target (taps, typed numbers):
/// the amal challenge's Istighfar and Durood, "as many as one reads" (the
/// owner, 2026-12-11). Its target still shows when the day is done.
bool dhikrHasNoCap(TrackerItem? item) =>
    item != null && _decodeMetadata(item.metadataJson)[dhikrNoCapKey] == true;

/// The `session_counts_json` key of what Durood/Istighfar reminders added
/// ("Recited"), kept apart from the routine times' counts.
const dhikrReminderBucketKey = 'reminder';

/// The part of a dhikr's day target that its Durood/Istighfar reminders
/// plan (`reminder_target`, kept up to date by `DhikrIntervalService`).
int dhikrReminderTargetOf(TrackerItem? item) {
  if (item == null) return 0;
  final value = _decodeMetadata(item.metadataJson)[dhikrReminderTargetKey];
  return value is num && value > 0 ? value.round() : 0;
}

/// Metadata key of [dhikrReminderTargetOf].
const dhikrReminderTargetKey = 'reminder_target';

/// Metadata key of a day target the user typed for a dhikr whose target
/// the Durood/Istighfar reminders keep ([TrackerRepositoryDhikrExtension
/// .applyDhikrReminderTarget]); the app's own default (100) is not one.
const dhikrUserDayTargetKey = 'user_day_target';

/// The metadata key of a dhikr hidden by [TrackerRepositoryDhikrExtension
/// .mergeDhikrItemInto]: the remote id of the dhikr it went into.
const dhikrMergedIntoKey = 'merged_into';

/// The sum of a dhikr's own targets in its routine times (0 with none).
int dhikrRoutineTargetSum(TrackerItem item) {
  var sum = 0;
  for (final key in RoutineTimeKey.listFromValue(item.routineSlot)) {
    sum += dhikrRoutineSlotTarget(item, key);
  }
  return sum;
}

/// The most a dhikr counts in a day: [dayTarget], or the sum of its times'
/// own targets (its routine times and any `slot_targets`) when that is more.
int dhikrDayCountLimit(TrackerItem? item, int dayTarget) {
  if (item == null) return dayTarget;
  final keys = <String>{
    for (final key in RoutineTimeKey.listFromValue(item.routineSlot)) key.value,
  };
  final targets = _decodeMetadata(item.metadataJson)['slot_targets'];
  if (targets is Map) keys.addAll(targets.keys.map((key) => '$key'));
  var sum = 0;
  for (final key in keys) {
    final timeKey = RoutineTimeKey.tryParse(key);
    if (timeKey != null) sum += dhikrRoutineSlotTarget(item, timeKey);
  }
  return sum > dayTarget ? sum : dayTarget;
}

/// A dhikr's own target in routine time [slot] (its `slot_targets`, else
/// its per-session target); 0 when it has none. Same rule as the routine
/// page's `getSessionTargetForSlot`.
int dhikrRoutineSlotTarget(TrackerItem? item, RoutineTimeKey slot) {
  if (item == null) return 0;
  final targets = _decodeMetadata(item.metadataJson)['slot_targets'];
  if (targets is Map && targets.containsKey(slot.value)) {
    final value = targets[slot.value];
    return value is num && value > 0 ? value.round() : 0;
  }
  final session = item.sessionTarget;
  return session != null && session > 0 ? session.round() : 0;
}
