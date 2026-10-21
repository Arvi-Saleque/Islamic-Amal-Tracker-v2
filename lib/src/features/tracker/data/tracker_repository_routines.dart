part of 'tracker_repository.dart';

extension TrackerRepositoryRoutinesExtension on TrackerRepository {
  Future<void> updateTrackerItemRoutineSlot({
    required String trackerItemId,
    required RoutineSlot? slot,
  }) {
    return _updateTrackerItemRoutineSlot(
      trackerItemId: trackerItemId,
      routineSlot: slot?.value,
    );
  }

  /// Moves an item from the slot a single-slot picker showed ([from]) to
  /// [to], keeping any other routine the item is in. [to] == null removes
  /// the item from every routine.
  Future<void> moveTrackerItemRoutineSlot({
    required String trackerItemId,
    required RoutineSlot? from,
    required RoutineSlot? to,
  }) async {
    final existing = await _getTrackerItem(trackerItemId);
    if (existing == null) return;
    final current = RoutineSlot.listFromValue(existing.routineSlot);
    await updateTrackerItemRoutineSlots(
      trackerItemId: trackerItemId,
      slots: RoutineSlot.replaceInList(current, from: from, to: to),
    );
  }

  Future<void> updateTrackerItemRoutineSlots({
    required String trackerItemId,
    required List<RoutineSlot> slots,
  }) async {
    final existingItem = await _getTrackerItem(trackerItemId);
    if (existingItem == null) return;

    final existingSlotsString = existingItem.routineSlot;
    final Set<String> existingSlots =
        (existingSlotsString != null && existingSlotsString.isNotEmpty)
        ? existingSlotsString.split(',').map((s) => s.trim()).toSet()
        : {};

    final nextSlotsSet = slots.map((s) => s.value).toSet();
    if (existingSlots.length == nextSlotsSet.length &&
        existingSlots.containsAll(nextSlotsSet)) {
      return;
    }

    final syncIdentity = await _syncIdentity();
    final now = DateTime.now().toUtc();

    await _syncTransaction.runSyncWrite(() async {
      Map<String, dynamic> decoded = {};
      if (existingItem.metadataJson != null &&
          existingItem.metadataJson!.isNotEmpty) {
        try {
          decoded = jsonDecode(existingItem.metadataJson!);
        } catch (_) {}
      }

      final slotSortOrders = Map<String, dynamic>.from(
        decoded['slot_sort_orders'] ?? {},
      );
      bool changed = false;

      for (final slot in slots) {
        if (!existingSlots.contains(slot.value)) {
          final slotItems =
              await (_database.select(_database.trackerItems)..where(
                    (item) =>
                        item.isArchived.equals(false) &
                        item.routineSlot.isNotNull() &
                        item.deletedAt.isNull(),
                  ))
                  .get();

          int maxOrder = 0;
          for (final item in slotItems) {
            if (item.routineSlot == null) continue;
            final itemSlots = item.routineSlot!.split(',').map((s) => s.trim());
            if (itemSlots.contains(slot.value)) {
              int orderVal = item.sortOrder;
              if (item.metadataJson != null && item.metadataJson!.isNotEmpty) {
                try {
                  final meta = jsonDecode(item.metadataJson!);
                  if (meta['slot_sort_orders'] is Map &&
                      meta['slot_sort_orders'].containsKey(slot.value)) {
                    orderVal = (meta['slot_sort_orders'][slot.value] as num)
                        .toInt();
                  }
                } catch (_) {}
              }
              if (orderVal > maxOrder) {
                maxOrder = orderVal;
              }
            }
          }
          slotSortOrders[slot.value] = maxOrder + 10;
          changed = true;
        }
      }

      final Set<String> nextSlotsSet = slots.map((s) => s.value).toSet();
      for (final existingSlot in existingSlots) {
        if (!nextSlotsSet.contains(existingSlot)) {
          slotSortOrders.remove(existingSlot);
          changed = true;
        }
      }

      if (changed) {
        decoded['slot_sort_orders'] = slotSortOrders;
        if (slotSortOrders.isEmpty) {
          decoded.remove('slot_sort_orders');
        }
      }

      final slotsString = slots.isEmpty
          ? null
          : slots.map((s) => s.value).join(',');

      final updatedItem = existingItem.copyWith(
        routineSlot: Value(slotsString),
        metadataJson: Value(decoded.isEmpty ? null : jsonEncode(decoded)),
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

  Future<void> removeTrackerItemRoutineSlot({
    required String trackerItemId,
    required RoutineSlot slot,
  }) async {
    final existing = await _getTrackerItem(trackerItemId);
    if (existing == null) return;

    // Update routine slots
    final existingSlots = [
      if (existing.routineSlot != null) ...existing.routineSlot!.split(','),
    ].map((s) => s.trim()).where((s) => s.isNotEmpty).toSet().toList();
    existingSlots.remove(slot.value);

    final newSlotsString = existingSlots.isEmpty
        ? null
        : existingSlots.join(',');

    // Update metadata to remove slot target & slot sort order
    String? newMetadataJson = existing.metadataJson;
    if (newMetadataJson != null) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(newMetadataJson);
        bool changed = false;
        if (decoded.containsKey('slot_targets') &&
            decoded['slot_targets'] is Map) {
          final slotTargets = Map<String, dynamic>.from(
            decoded['slot_targets'],
          );
          if (slotTargets.containsKey(slot.value)) {
            slotTargets.remove(slot.value);
            changed = true;
            if (slotTargets.isEmpty) {
              decoded.remove('slot_targets');
            } else {
              decoded['slot_targets'] = slotTargets;
            }
          }
        }
        if (decoded.containsKey('slot_sort_orders') &&
            decoded['slot_sort_orders'] is Map) {
          final slotSortOrders = Map<String, dynamic>.from(
            decoded['slot_sort_orders'],
          );
          if (slotSortOrders.containsKey(slot.value)) {
            slotSortOrders.remove(slot.value);
            changed = true;
            if (slotSortOrders.isEmpty) {
              decoded.remove('slot_sort_orders');
            } else {
              decoded['slot_sort_orders'] = slotSortOrders;
            }
          }
        }
        if (changed) {
          newMetadataJson = decoded.isEmpty ? null : jsonEncode(decoded);
        }
      } catch (_) {}
    }

    return _updateTrackerItemAndEnqueue(
      trackerItemId: trackerItemId,
      update: (item, now, syncIdentity) => item.copyWith(
        routineSlot: Value(newSlotsString),
        metadataJson: Value(newMetadataJson),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: item.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
  }

  Stream<Map<RoutineSlot, List<TrackerItem>>> watchItemsByRoutineSlot() {
    final query = _database.select(_database.trackerItems)
      ..where(
        (item) =>
            item.isArchived.equals(false) &
            item.routineSlot.isNotNull() &
            item.deletedAt.isNull(),
      );

    return query.watch().map((items) {
      final grouped = <RoutineSlot, List<TrackerItem>>{};
      for (final item in items) {
        if (item.routineSlot == null) continue;
        final slotValues = item.routineSlot!.split(',');
        for (final val in slotValues) {
          final slot = RoutineSlot.fromValue(val.trim());
          if (slot != null) {
            grouped.putIfAbsent(slot, () => []).add(item);
          }
        }
      }

      for (final entry in grouped.entries) {
        final slot = entry.key;
        final list = entry.value;
        list.sort((a, b) {
          int getOrder(TrackerItem item) {
            if (item.metadataJson != null) {
              try {
                final Map<String, dynamic> decoded = jsonDecode(
                  item.metadataJson!,
                );
                if (decoded.containsKey('slot_sort_orders') &&
                    decoded['slot_sort_orders'] is Map) {
                  final orders = decoded['slot_sort_orders'] as Map;
                  if (orders.containsKey(slot.value)) {
                    return (orders[slot.value] as num).toInt();
                  }
                }
              } catch (_) {}
            }
            return item.sortOrder;
          }

          final orderA = getOrder(a);
          final orderB = getOrder(b);
          if (orderA != orderB) {
            return orderA.compareTo(orderB);
          }
          return a.id.compareTo(b.id);
        });
      }

      return grouped;
    });
  }

  Future<void> reorderRoutineItems({
    required RoutineSlot slot,
    required List<String> orderedItemIds,
  }) async {
    final syncIdentity = await _syncIdentity();
    final now = DateTime.now().toUtc();

    await _syncTransaction.runSyncWrite(() async {
      for (int i = 0; i < orderedItemIds.length; i++) {
        final itemId = orderedItemIds[i];
        final existing = await _getTrackerItem(itemId);
        if (existing == null || existing.deletedAt != null) continue;

        final newOrderValue = (i + 1) * 10;

        Map<String, dynamic> decoded = {};
        if (existing.metadataJson != null &&
            existing.metadataJson!.isNotEmpty) {
          try {
            decoded = jsonDecode(existing.metadataJson!);
          } catch (_) {}
        }

        final slotSortOrders = Map<String, dynamic>.from(
          decoded['slot_sort_orders'] ?? {},
        );
        slotSortOrders[slot.value] = newOrderValue;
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
}
