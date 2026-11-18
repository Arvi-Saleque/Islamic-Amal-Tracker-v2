part of 'tracker_repository.dart';

extension TrackerRepositoryDuaBridgeExtension on TrackerRepository {
  /// Adds [dua] to the daily amal list, in routine time [slot] (built-in or
  /// own). For a dua that is already there, [slot] replaces the time a
  /// picker showed (its first) and keeps the others; with [updateSlot]
  /// false the times are not touched at all.
  Future<AddDuaToRoutineResult> addDuaToRoutine(
    DuaEntry dua,
    RoutineTimeKey? slot, {
    bool updateSlot = true,
  }) async {
    final existingItems = await getItems(TrackerSection.dailyAmal);
    TrackerItem? existingItem;
    for (final item in existingItems) {
      final metadata = _decodeMetadata(item.metadataJson);
      if (metadata['source'] == 'dua' && metadata['duaId'] == dua.id) {
        existingItem = item;
        break;
      }
    }
    // An item of this dua that lost its link (CLAUDE.md section 82) is
    // linked again instead of being copied.
    existingItem ??= await _relinkLostDuaItem(dua, existingItems);

    if (existingItem != null) {
      if (updateSlot) {
        await moveItemTime(
          trackerItemId: existingItem.id,
          from: RoutineTimeKey.firstFromValue(existingItem.routineSlot),
          to: slot,
        );
      }
      return AddDuaToRoutineResult(
        trackerItemId: existingItem.id,
        wasCreated: false,
      );
    }

    final categoryId = await _ensureDailyAmalDuaCategory(this);
    final trackerItemId = await createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: dua.title,
      trackerType: TrackerType.boolean,
      description: dua.englishMeaning,
      iconKey: 'menu_book',
      colorToken: 'amal',
      metadataJson: jsonEncode({
        'source': 'dua',
        'duaId': dua.id,
        'sourceReference': dua.sourceReference,
      }),
    );

    if (slot != null) {
      await setItemTimeKeys(trackerItemId: trackerItemId, keys: [slot]);
    }

    return AddDuaToRoutineResult(
      trackerItemId: trackerItemId,
      wasCreated: true,
    );
  }

  /// Puts [dua] in exactly the routine times [keys] (none: in the daily
  /// amal list without a time). A dua may be in several times (after Fajr
  /// and after Maghrib); before 2026-11-18 a second time replaced the
  /// first.
  Future<AddDuaToRoutineResult> setDuaRoutineTimes(
    DuaEntry dua,
    List<RoutineTimeKey> keys,
  ) async {
    final result = await addDuaToRoutine(dua, null, updateSlot: false);
    await setItemTimeKeys(trackerItemId: result.trackerItemId, keys: keys);
    return result;
  }

  Future<TrackerItem?> _relinkLostDuaItem(
    DuaEntry dua,
    List<TrackerItem> items,
  ) async {
    final categories = await getCategories(TrackerSection.dailyAmal);
    final duaCategoryIds = {
      for (final category in categories)
        if (category.name.trim().toLowerCase() == 'dua') category.id,
    };
    final title = dua.title.trim();
    final lost = [
      for (final item in items)
        if (duaCategoryIds.contains(item.categoryId) &&
            item.title.trim() == title &&
            !_decodeMetadata(item.metadataJson).containsKey('source'))
          item,
    ];
    if (lost.length != 1) return null;

    final metadata = ItemMetadataSync.decode(lost.single.metadataJson)
      ..['source'] = 'dua'
      ..['duaId'] = dua.id
      ..['sourceReference'] = dua.sourceReference;
    await _writeRepairedMetadata(
      lost.single.id,
      ItemMetadataSync.encode(metadata),
    );
    return _getTrackerItem(lost.single.id);
  }

  Future<void> addDuaToRoutineById(String duaId, RoutineTimeKey? slot) async {
    final dua = await (_database.select(
      _database.duaEntries,
    )..where((tbl) => tbl.id.equals(duaId))).getSingleOrNull();
    if (dua != null) {
      await addDuaToRoutine(dua, slot);
    }
  }
}

Future<String> _ensureDailyAmalDuaCategory(TrackerRepository repository) async {
  final categories = await repository.getCategories(TrackerSection.dailyAmal);
  final existing = categories.where(
    (category) => category.name.trim().toLowerCase() == 'dua',
  );

  if (existing.isNotEmpty) {
    return existing.first.id;
  }

  return repository.createCategory(
    section: TrackerSection.dailyAmal,
    name: 'Dua',
    iconKey: 'checklist',
    colorToken: 'amal',
  );
}
