part of 'tracker_repository.dart';

extension TrackerRepositoryDuaBridgeExtension on TrackerRepository {
  /// Adds [dua] to the daily amal list, in routine [slot]. For a dua that is
  /// already there, [slot] replaces the routine a picker showed (its first)
  /// and keeps the others; with [updateSlot] false the routines are not
  /// touched at all.
  Future<AddDuaToRoutineResult> addDuaToRoutine(
    DuaEntry dua,
    RoutineSlot? slot, {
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

    if (existingItem != null) {
      if (updateSlot) {
        await moveTrackerItemRoutineSlot(
          trackerItemId: existingItem.id,
          from: RoutineSlot.firstFromValue(existingItem.routineSlot),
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
      await updateTrackerItemRoutineSlots(
        trackerItemId: trackerItemId,
        slots: [slot],
      );
    }

    return AddDuaToRoutineResult(
      trackerItemId: trackerItemId,
      wasCreated: true,
    );
  }

  Future<void> addDuaToRoutineById(String duaId, RoutineSlot? slot) async {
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
