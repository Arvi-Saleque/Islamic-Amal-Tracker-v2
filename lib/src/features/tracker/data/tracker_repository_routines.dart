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

  Future<void> updateTrackerItemRoutineSlots({
    required String trackerItemId,
    required List<RoutineSlot> slots,
  }) {
    final slotsString = slots.isEmpty
        ? null
        : slots.map((s) => s.value).join(',');
    return _updateTrackerItemRoutineSlot(
      trackerItemId: trackerItemId,
      routineSlot: slotsString,
    );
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

    // Update metadata to remove slot target
    String? newMetadataJson = existing.metadataJson;
    if (newMetadataJson != null) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(newMetadataJson);
        if (decoded.containsKey('slot_targets') &&
            decoded['slot_targets'] is Map) {
          final slotTargets = Map<String, dynamic>.from(decoded['slot_targets']);
          slotTargets.remove(slot.value);
          if (slotTargets.isEmpty) {
            decoded.remove('slot_targets');
          } else {
            decoded['slot_targets'] = slotTargets;
          }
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
      )
      ..orderBy([(item) => OrderingTerm.asc(item.sortOrder)]);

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
      return grouped;
    });
  }

  Future<void> reorderRoutineItems(List<String> orderedItemIds) async {
    final syncIdentity = await _syncIdentity();
    final now = DateTime.now().toUtc();

    await _syncTransaction.runSyncWrite(() async {
      for (int i = 0; i < orderedItemIds.length; i++) {
        final itemId = orderedItemIds[i];
        final existing = await _getTrackerItem(itemId);
        if (existing == null || existing.deletedAt != null) continue;

        // Use a spaced sortOrder so there's room between items in the future
        final newSortOrder = (i + 1) * 10;

        if (existing.sortOrder == newSortOrder) continue;

        final updatedItem = existing.copyWith(
          sortOrder: newSortOrder,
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
