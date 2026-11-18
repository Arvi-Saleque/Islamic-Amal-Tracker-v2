part of 'tracker_repository.dart';

/// One-time repair of tracker item metadata lost to the sync bug fixed on
/// 2026-11-17 (CLAUDE.md section 82). Run by ItemMetadataRepair
/// (lib/core/sync/application/item_metadata_repair.dart).
extension TrackerRepositoryMetadataRepairExtension on TrackerRepository {
  /// Adds to each local item the metadata keys its server row has and the
  /// item lacks ([ItemMetadataSync.fill]; the phone's keys win), and pushes
  /// items whose server row has no `metadata_json`, so the server gets it.
  /// [serverMetadata] maps server row ids to [ItemMetadataSync.fromRemote];
  /// [serverLacksMetadataJson] holds the ids of rows whose `metadata_json`
  /// is empty. Returns how many items it wrote.
  Future<int> repairItemMetadataFromServer(
    Map<String, RemoteItemMetadata?> serverMetadata, {
    required Set<String> serverLacksMetadataJson,
  }) async {
    if (serverMetadata.isEmpty) return 0;
    final items =
        await (_database.select(_database.trackerItems)..where(
              (item) =>
                  item.remoteId.isIn(serverMetadata.keys) &
                  item.deletedAt.isNull(),
            ))
            .get();

    var written = 0;
    for (final item in items) {
      final filled = ItemMetadataSync.fill(
        item.metadataJson,
        serverMetadata[item.remoteId],
      );
      if (filled == null) continue;
      final changed = !ItemMetadataSync.sameMetadata(filled, item.metadataJson);
      final serverLacksIt = serverLacksMetadataJson.contains(item.remoteId);
      if (!changed && !serverLacksIt) continue;
      await _writeRepairedMetadata(item.id, filled);
      written++;
    }
    return written;
  }

  /// Links daily amal items of the "Dua" category that lost their dua link
  /// (no `source` in their metadata) to the dua [duaForTitle] finds for
  /// their title (null when none or more than one dua has it). Returns how
  /// many items it linked.
  Future<int> relinkDuaItemsByTitle(
    DuaEntry? Function(String title) duaForTitle,
  ) async {
    final categories = await getCategories(TrackerSection.dailyAmal);
    final duaCategoryIds = {
      for (final category in categories)
        if (category.name.trim().toLowerCase() == 'dua') category.id,
    };
    if (duaCategoryIds.isEmpty) return 0;

    var linked = 0;
    for (final item in await getItems(TrackerSection.dailyAmal)) {
      if (!duaCategoryIds.contains(item.categoryId)) continue;
      final metadata = ItemMetadataSync.decode(item.metadataJson);
      if (metadata.containsKey('source')) continue;
      final dua = duaForTitle(item.title);
      if (dua == null) continue;
      metadata
        ..['source'] = 'dua'
        ..['duaId'] = dua.id
        ..['sourceReference'] = dua.sourceReference;
      await _writeRepairedMetadata(item.id, ItemMetadataSync.encode(metadata));
      linked++;
    }
    return linked;
  }

  /// Merges daily amal items linked to the same dua (copies made because a
  /// lost link hid the first one from addDuaToRoutine) into one: the one
  /// with a reminder, else the oldest. It takes the routine times of all of
  /// them and the others are archived (their history stays). A dua with
  /// more than one copy that has a reminder is left alone. Returns how many
  /// items it archived.
  Future<int> mergeDuplicateDuaItems() async {
    final byDua = <String, List<TrackerItem>>{};
    for (final item in await getItems(TrackerSection.dailyAmal)) {
      final metadata = ItemMetadataSync.decode(item.metadataJson);
      final duaId = metadata['duaId'];
      if (metadata['source'] != 'dua' || duaId is! String || duaId.isEmpty) {
        continue;
      }
      byDua.putIfAbsent(duaId, () => []).add(item);
    }

    var archived = 0;
    for (final copies in byDua.values) {
      if (copies.length < 2) continue;
      final withReminder = <TrackerItem>[
        for (final item in copies)
          if (item.reminderEnabled || await _hasActiveReminderRule(item.id))
            item,
      ];
      if (withReminder.length > 1) continue;

      final keeper = withReminder.isNotEmpty
          ? withReminder.single
          : (copies.toList()..sort(_olderFirst)).first;
      final others = copies.where((item) => item.id != keeper.id).toList()
        ..sort(_olderFirst);

      final keys = <RoutineTimeKey>[
        ...RoutineTimeKey.listFromValue(keeper.routineSlot),
      ];
      for (final other in others) {
        for (final key in RoutineTimeKey.listFromValue(other.routineSlot)) {
          if (!keys.contains(key)) keys.add(key);
        }
      }
      await setItemTimeKeys(trackerItemId: keeper.id, keys: keys);

      for (final other in others) {
        await archiveTrackerItem(other.id);
        archived++;
      }
    }
    return archived;
  }

  Future<bool> _hasActiveReminderRule(String trackerItemId) async {
    final rule =
        await (_database.select(_database.reminderRules)
              ..where(
                (rule) =>
                    rule.targetType.equals(
                      ReminderTargetType.trackerItem.value,
                    ) &
                    rule.targetId.equals(trackerItemId) &
                    rule.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    return rule != null;
  }

  Future<void> _writeRepairedMetadata(String trackerItemId, String? metadata) {
    return _updateTrackerItemAndEnqueue(
      trackerItemId: trackerItemId,
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        metadataJson: Value(metadata),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
  }
}

int _olderFirst(TrackerItem a, TrackerItem b) {
  final byCreated = a.createdAt.compareTo(b.createdAt);
  return byCreated != 0 ? byCreated : a.id.compareTo(b.id);
}
