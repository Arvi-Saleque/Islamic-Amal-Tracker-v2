part of 'tracker_repository.dart';

/// Routine times of tracker items: the one place that writes
/// `tracker_items.routine_slot` (a comma list of [RoutineTimeKey] values)
/// and the per-time `slot_sort_orders` / `slot_targets` in `metadata_json`.
///
/// Every write keeps keys it does not know (custom times `time:<id>`, keys
/// of newer builds); see docs/notes/time_system_design.md, section 5. The
/// [RoutineSlot] methods are the older API and call the key methods.
extension TrackerRepositoryRoutinesExtension on TrackerRepository {
  // Key API -------------------------------------------------------------------

  /// Sets the item's routine times to [keys] (in this order). A key that is
  /// new to the item goes last in that time; a key the item leaves loses its
  /// order and target.
  Future<void> setItemTimeKeys({
    required String trackerItemId,
    required List<RoutineTimeKey> keys,
  }) async {
    final existingItem = await _getTrackerItem(trackerItemId);
    if (existingItem == null) return;

    final existingKeys = RoutineTimeKey.listFromValue(existingItem.routineSlot);
    final nextKeys = <RoutineTimeKey>[];
    for (final key in keys) {
      if (!nextKeys.contains(key)) nextKeys.add(key);
    }
    final nextValue = RoutineTimeKey.joinValue(nextKeys);
    if (nextValue == RoutineTimeKey.joinValue(existingKeys)) return;

    final syncIdentity = await _syncIdentity();
    final now = DateTime.now().toUtc();

    await _syncTransaction.runSyncWrite(() async {
      final decoded = _decodeRoutineMetadata(existingItem.metadataJson);
      final slotSortOrders = Map<String, dynamic>.from(
        decoded['slot_sort_orders'] as Map? ?? const {},
      );
      final slotTargets = Map<String, dynamic>.from(
        decoded['slot_targets'] as Map? ?? const {},
      );

      for (final key in nextKeys) {
        if (existingKeys.contains(key)) continue;
        slotSortOrders[key.value] = await _nextOrderInTime(key) + 10;
      }
      for (final key in existingKeys) {
        if (nextKeys.contains(key)) continue;
        slotSortOrders.remove(key.value);
        slotTargets.remove(key.value);
      }
      _putOrRemove(decoded, 'slot_sort_orders', slotSortOrders);
      _putOrRemove(decoded, 'slot_targets', slotTargets);

      // A dhikr counts per time: a new time gets the per-time count and
      // the day's target follows the times ([dhikrPerTimeTargets]).
      var metadata = decoded;
      var targetValue = existingItem.targetValue;
      var sessionTarget = existingItem.sessionTarget;
      if (existingItem.section == TrackerSection.dhikr.value) {
        final targets = dhikrPerTimeTargets(
          keys: [for (final key in nextKeys) key.value],
          metadata: decoded,
          targetValue: targetValue,
          sessionTarget: sessionTarget,
        );
        metadata = targets.metadata;
        targetValue = targets.targetValue;
        sessionTarget = targets.sessionTarget;
      }

      final updatedItem = existingItem.copyWith(
        userId: Value(existingItem.userId ?? syncIdentity.userId),
        routineSlot: Value(nextValue),
        targetValue: Value(targetValue),
        sessionTarget: Value(sessionTarget),
        metadataJson: Value(metadata.isEmpty ? null : jsonEncode(metadata)),
        updatedAt: now,
        syncStatus: syncIdentity.syncStatus,
        version: existingItem.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );

      await _database
          .into(_database.trackerItems)
          .insertOnConflictUpdate(updatedItem.toCompanion(false));

      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueTrackerItemUpsert(
          updatedItem,
          baseVersion: _baseVersionForLocalSyncRow(existingItem),
        );
      }
    });
  }

  /// Puts every dhikr in routine times on the per-time rule
  /// ([dhikrPerTimeTargets]): existing ones, ones an older build or another
  /// device wrote. Run on app start and when the day changes; an item
  /// already on the rule is not written again. Returns how many changed.
  Future<int> normalizeDhikrPerTimeTargets() async {
    var changed = 0;
    for (final item in await getItems(TrackerSection.dhikr)) {
      final metadata = _decodeRoutineMetadata(item.metadataJson);
      final targets = dhikrPerTimeTargets(
        keys: [
          for (final key in RoutineTimeKey.listFromValue(item.routineSlot))
            key.value,
        ],
        metadata: metadata,
        targetValue: item.targetValue,
        sessionTarget: item.sessionTarget,
      );
      final nextJson = targets.metadata.isEmpty
          ? null
          : jsonEncode(targets.metadata);
      final same =
          ItemMetadataSync.sameMetadata(nextJson, item.metadataJson) &&
          targets.targetValue == item.targetValue;
      if (same) continue;
      await _updateTrackerItemAndEnqueue(
        trackerItemId: item.id,
        update: (existing, now, syncIdentity) => existing.copyWith(
          userId: Value(existing.userId ?? syncIdentity.userId),
          targetValue: Value(targets.targetValue),
          sessionTarget: Value(targets.sessionTarget),
          metadataJson: Value(nextJson),
          syncStatus: syncIdentity.syncStatus,
          updatedAt: now,
          version: existing.version + 1,
          sourceDeviceId: Value(syncIdentity.deviceId),
        ),
      );
      changed++;
    }
    return changed;
  }

  /// Sets a dhikr's per-time count to [perTime] and each of its times'
  /// count to [slotTargets] (a time not in it gets [perTime]). An amal
  /// challenge uses it so a dhikr that had no times does not take its old
  /// day target as the per-time count (100 a day = 100 after each prayer).
  Future<bool> setDhikrPerTime(
    String trackerItemId,
    double perTime, {
    Map<String, double> slotTargets = const {},
  }) async {
    final item = await _getTrackerItem(trackerItemId);
    if (item == null || item.section != TrackerSection.dhikr.value) {
      return false;
    }
    final keys = [
      for (final key in RoutineTimeKey.listFromValue(item.routineSlot))
        key.value,
    ];
    if (keys.isEmpty) return false;
    final metadata = _decodeRoutineMetadata(item.metadataJson)
      ..[dhikrPerTimeKey] = perTime
      ..['slot_targets'] = {
        for (final key in keys) key: slotTargets[key] ?? perTime,
      };
    final targets = dhikrPerTimeTargets(
      keys: keys,
      metadata: metadata,
      targetValue: item.targetValue,
      sessionTarget: item.sessionTarget,
    );
    final nextJson = jsonEncode(targets.metadata);
    if (ItemMetadataSync.sameMetadata(nextJson, item.metadataJson) &&
        targets.targetValue == item.targetValue) {
      return false;
    }
    await _updateTrackerItemAndEnqueue(
      trackerItemId: item.id,
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        targetValue: Value(targets.targetValue),
        sessionTarget: Value(targets.sessionTarget),
        metadataJson: Value(nextJson),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
    return true;
  }

  /// Raises a dhikr's per-time count to at least [minimum], and every time's
  /// own number below it; higher counts stay (an amal challenge asks for a
  /// minimum, 2026-12-04). Returns whether it changed.
  Future<bool> raiseDhikrPerTimeMinimum(
    String trackerItemId,
    double minimum,
  ) async {
    final item = await _getTrackerItem(trackerItemId);
    if (item == null || item.section != TrackerSection.dhikr.value) {
      return false;
    }
    final keys = [
      for (final key in RoutineTimeKey.listFromValue(item.routineSlot))
        key.value,
    ];
    final metadata = _decodeRoutineMetadata(item.metadataJson);
    final stored = metadata[dhikrPerTimeKey];
    final current = stored is num && stored > 0
        ? stored.toDouble()
        : (item.targetValue ?? 0);
    if (current < minimum) metadata[dhikrPerTimeKey] = minimum;
    final own = metadata['slot_targets'];
    if (own is Map) {
      metadata['slot_targets'] = {
        for (final entry in own.entries)
          entry.key: entry.value is num && (entry.value as num) < minimum
              ? minimum
              : entry.value,
      };
    }
    final targets = dhikrPerTimeTargets(
      keys: keys,
      metadata: metadata,
      targetValue: keys.isEmpty
          ? (current < minimum ? minimum : item.targetValue)
          : item.targetValue,
      sessionTarget: item.sessionTarget,
    );
    final nextJson = targets.metadata.isEmpty
        ? null
        : jsonEncode(targets.metadata);
    if (ItemMetadataSync.sameMetadata(nextJson, item.metadataJson) &&
        targets.targetValue == item.targetValue) {
      return false;
    }
    await _updateTrackerItemAndEnqueue(
      trackerItemId: item.id,
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        targetValue: Value(targets.targetValue),
        sessionTarget: Value(targets.sessionTarget),
        metadataJson: Value(nextJson),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
    return true;
  }

  /// Raises a dhikr's day target to at least [minimum]; a day target at or
  /// above it stays as it is (Niyamah challenge, the owner, 2026-12-06:
  /// "100 a day, if someone has more, leave it"). In routine times every
  /// time gets at least its share (`minimum / times`, rounded up); without
  /// times the day target is raised and kept as the user's own
  /// ([dhikrUserDayTargetKey]) so a reminder target does not lower it.
  /// Returns whether it changed.
  Future<bool> raiseDhikrDayTargetMinimum(
    String trackerItemId,
    double minimum,
  ) async {
    final item = await _getTrackerItem(trackerItemId);
    if (item == null || item.section != TrackerSection.dhikr.value) {
      return false;
    }
    final keys = RoutineTimeKey.listFromValue(item.routineSlot);
    final metadata = _decodeRoutineMetadata(item.metadataJson);
    final user = metadata[dhikrUserDayTargetKey];
    final userBelow = user is! num || user < minimum;
    if ((item.targetValue ?? 0) >= minimum) {
      // Already there (a card made at 100): the minimum is still kept as
      // the user's own, so the reminders' plan for the rest of the day
      // (say 88 after a 5 PM install) never takes it below (2026-12-11).
      if (keys.isNotEmpty || !userBelow) return false;
    } else if (keys.isNotEmpty) {
      return raiseDhikrPerTimeMinimum(
        trackerItemId,
        (minimum / keys.length).ceilToDouble(),
      );
    }
    if (userBelow) metadata[dhikrUserDayTargetKey] = minimum.round();
    final target = (item.targetValue ?? 0) >= minimum
        ? item.targetValue!
        : minimum;
    final nextJson = jsonEncode(metadata);
    await _updateTrackerItemAndEnqueue(
      trackerItemId: item.id,
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        targetValue: Value(target),
        metadataJson: Value(nextJson),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
    return true;
  }

  /// Moves the item from [from] (the time a single choice showed) to [to],
  /// keeping its other times. [to] == null takes it out of every time.
  Future<void> moveItemTime({
    required String trackerItemId,
    required RoutineTimeKey? from,
    required RoutineTimeKey? to,
  }) async {
    final existing = await _getTrackerItem(trackerItemId);
    if (existing == null) return;
    await setItemTimeKeys(
      trackerItemId: trackerItemId,
      keys: RoutineTimeKey.replaceInList(
        RoutineTimeKey.listFromValue(existing.routineSlot),
        from: from,
        to: to,
      ),
    );
  }

  Future<void> addItemToTime({
    required String trackerItemId,
    required RoutineTimeKey key,
  }) async {
    final existing = await _getTrackerItem(trackerItemId);
    if (existing == null) return;
    final current = RoutineTimeKey.listFromValue(existing.routineSlot);
    if (current.contains(key)) return;
    await setItemTimeKeys(
      trackerItemId: trackerItemId,
      keys: [...current, key],
    );
  }

  Future<void> removeItemFromTime({
    required String trackerItemId,
    required RoutineTimeKey key,
  }) async {
    final existing = await _getTrackerItem(trackerItemId);
    if (existing == null) return;
    final current = RoutineTimeKey.listFromValue(existing.routineSlot);
    if (!current.contains(key)) return;
    await setItemTimeKeys(
      trackerItemId: trackerItemId,
      keys: [
        for (final other in current)
          if (other != key) other,
      ],
    );
  }

  /// Takes [key] out of every item (a custom time was deleted). Items in no
  /// other time end up in "any time". Returns how many items changed.
  Future<int> removeTimeKeyFromAllItems(RoutineTimeKey key) async {
    final items =
        await (_database.select(_database.trackerItems)..where(
              (item) => item.routineSlot.isNotNull() & item.deletedAt.isNull(),
            ))
            .get();
    var changed = 0;
    for (final item in items) {
      if (!RoutineTimeKey.listFromValue(item.routineSlot).contains(key)) {
        continue;
      }
      await removeItemFromTime(trackerItemId: item.id, key: key);
      changed++;
    }
    return changed;
  }

  /// Active items by routine time, each list in that time's order. Every
  /// key is kept, custom and unknown ones too.
  Stream<Map<RoutineTimeKey, List<TrackerItem>>> watchItemsByTimeKey() {
    final query = _database.select(_database.trackerItems)
      ..where(
        (item) =>
            item.isArchived.equals(false) &
            item.routineSlot.isNotNull() &
            item.deletedAt.isNull(),
      );

    return query.watch().map((items) {
      final grouped = <RoutineTimeKey, List<TrackerItem>>{};
      for (final item in items) {
        for (final key in RoutineTimeKey.listFromValue(item.routineSlot)) {
          grouped.putIfAbsent(key, () => []).add(item);
        }
      }
      for (final entry in grouped.entries) {
        entry.value.sort((a, b) {
          final byOrder = _orderInTime(
            a,
            entry.key,
          ).compareTo(_orderInTime(b, entry.key));
          return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
        });
      }
      return grouped;
    });
  }

  Future<void> reorderTimeItems({
    required RoutineTimeKey key,
    required List<String> orderedItemIds,
  }) async {
    final syncIdentity = await _syncIdentity();
    final now = DateTime.now().toUtc();

    await _syncTransaction.runSyncWrite(() async {
      for (int i = 0; i < orderedItemIds.length; i++) {
        final existing = await _getTrackerItem(orderedItemIds[i]);
        if (existing == null || existing.deletedAt != null) continue;

        final decoded = _decodeRoutineMetadata(existing.metadataJson);
        final slotSortOrders = Map<String, dynamic>.from(
          decoded['slot_sort_orders'] as Map? ?? const {},
        );
        slotSortOrders[key.value] = (i + 1) * 10;
        decoded['slot_sort_orders'] = slotSortOrders;
        final newMetadataJson = jsonEncode(decoded);
        if (existing.metadataJson == newMetadataJson) continue;

        final updatedItem = existing.copyWith(
          metadataJson: Value(newMetadataJson),
          updatedAt: now,
          syncStatus: syncIdentity.syncStatus,
          version: existing.version + 1,
          sourceDeviceId: Value(syncIdentity.deviceId),
        );

        await _database
            .into(_database.trackerItems)
            .insertOnConflictUpdate(updatedItem.toCompanion(false));

        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueTrackerItemUpsert(
            updatedItem,
            baseVersion: _baseVersionForLocalSyncRow(existing),
          );
        }
      }
    });
  }

  // Older RoutineSlot API ------------------------------------------------------

  /// Replaces every routine time of the item with [slot] (null: none).
  Future<void> updateTrackerItemRoutineSlot({
    required String trackerItemId,
    required RoutineSlot? slot,
  }) {
    return setItemTimeKeys(
      trackerItemId: trackerItemId,
      keys: [if (slot != null) RoutineTimeKey.builtin(slot)],
    );
  }

  /// Moves an item from the slot a single-slot picker showed ([from]) to
  /// [to], keeping any other routine the item is in. [to] == null removes
  /// the item from every routine.
  Future<void> moveTrackerItemRoutineSlot({
    required String trackerItemId,
    required RoutineSlot? from,
    required RoutineSlot? to,
  }) {
    return moveItemTime(
      trackerItemId: trackerItemId,
      from: from == null ? null : RoutineTimeKey.builtin(from),
      to: to == null ? null : RoutineTimeKey.builtin(to),
    );
  }

  /// Sets the item's built-in times to [slots]; its custom (and unknown)
  /// times are kept after them.
  Future<void> updateTrackerItemRoutineSlots({
    required String trackerItemId,
    required List<RoutineSlot> slots,
  }) async {
    final existing = await _getTrackerItem(trackerItemId);
    if (existing == null) return;
    final kept = RoutineTimeKey.listFromValue(
      existing.routineSlot,
    ).where((key) => !key.isBuiltin);
    await setItemTimeKeys(
      trackerItemId: trackerItemId,
      keys: [for (final slot in slots) RoutineTimeKey.builtin(slot), ...kept],
    );
  }

  Future<void> removeTrackerItemRoutineSlot({
    required String trackerItemId,
    required RoutineSlot slot,
  }) {
    return removeItemFromTime(
      trackerItemId: trackerItemId,
      key: RoutineTimeKey.builtin(slot),
    );
  }

  /// Built-in times only (the older routine page); see [watchItemsByTimeKey].
  Stream<Map<RoutineSlot, List<TrackerItem>>> watchItemsByRoutineSlot() {
    return watchItemsByTimeKey().map(
      (byKey) => {
        for (final entry in byKey.entries)
          if (entry.key.builtin != null) entry.key.builtin!: entry.value,
      },
    );
  }

  Future<void> reorderRoutineItems({
    required RoutineSlot slot,
    required List<String> orderedItemIds,
  }) {
    return reorderTimeItems(
      key: RoutineTimeKey.builtin(slot),
      orderedItemIds: orderedItemIds,
    );
  }

  // Helpers ---------------------------------------------------------------

  Map<String, dynamic> _decodeRoutineMetadata(String? json) {
    if (json == null || json.isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(json);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return <String, dynamic>{};
  }

  void _putOrRemove(
    Map<String, dynamic> target,
    String name,
    Map<String, dynamic> value,
  ) {
    if (value.isEmpty) {
      target.remove(name);
    } else {
      target[name] = value;
    }
  }

  int _orderInTime(TrackerItem item, RoutineTimeKey key) {
    final orders = _decodeRoutineMetadata(
      item.metadataJson,
    )['slot_sort_orders'];
    if (orders is Map && orders[key.value] is num) {
      return (orders[key.value] as num).toInt();
    }
    return item.sortOrder;
  }

  /// The highest order in [key]'s time (0 when empty).
  Future<int> _nextOrderInTime(RoutineTimeKey key) async {
    final items =
        await (_database.select(_database.trackerItems)..where(
              (item) =>
                  item.isArchived.equals(false) &
                  item.routineSlot.isNotNull() &
                  item.deletedAt.isNull(),
            ))
            .get();
    var maxOrder = 0;
    for (final item in items) {
      if (!RoutineTimeKey.listFromValue(item.routineSlot).contains(key)) {
        continue;
      }
      final order = _orderInTime(item, key);
      if (order > maxOrder) maxOrder = order;
    }
    return maxOrder;
  }

  /// Writes back an item's day target, times and metadata exactly as they
  /// were (an amal challenge 2 keeps them from before the join and puts
  /// them back when the user does not keep that amal after it). Returns
  /// whether it changed.
  Future<bool> restoreItemTargetsAndTimes({
    required String trackerItemId,
    required double? targetValue,
    required double? sessionTarget,
    required String? routineSlot,
    required String? metadataJson,
  }) async {
    final item = await _getTrackerItem(trackerItemId);
    if (item == null || item.deletedAt != null) return false;
    if (item.targetValue == targetValue &&
        item.sessionTarget == sessionTarget &&
        item.routineSlot == routineSlot &&
        ItemMetadataSync.sameMetadata(metadataJson, item.metadataJson)) {
      return false;
    }
    await _updateTrackerItemAndEnqueue(
      trackerItemId: item.id,
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        targetValue: Value(targetValue),
        sessionTarget: Value(sessionTarget),
        routineSlot: Value(routineSlot),
        metadataJson: Value(metadataJson),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
    return true;
  }
}
