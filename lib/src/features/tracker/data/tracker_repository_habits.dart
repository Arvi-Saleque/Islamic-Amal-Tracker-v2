part of 'tracker_repository.dart';

/// Routine habits (2026-11-18): everyday things (walk, exercise, meals)
/// that live only in the routine. See `TrackerSection.habit`.
extension TrackerRepositoryHabitsExtension on TrackerRepository {
  /// The hidden category habits belong to, made on first use. It is a
  /// daily-amal category (the server takes only four sections for
  /// categories) that the amal lists leave out.
  Future<String> routineHabitCategoryId() async {
    final existing =
        await (_database.select(_database.trackerCategories)
              ..where(
                (category) =>
                    category.iconKey.equals(routineHabitCategoryIconKey) &
                    category.isArchived.equals(false) &
                    category.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) return existing.id;
    return createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Habits',
      iconKey: routineHabitCategoryIconKey,
      colorToken: 'amal',
    );
  }

  /// A new habit named [title] in routine times [keys].
  Future<String> createRoutineHabit({
    required String title,
    List<RoutineTimeKey> keys = const [],
  }) async {
    final id = await createTrackerItem(
      section: TrackerSection.habit,
      categoryId: await routineHabitCategoryId(),
      title: title.trim(),
      trackerType: TrackerType.boolean,
      iconKey: 'repeat',
      colorToken: 'amal',
    );
    if (keys.isNotEmpty) {
      await setItemTimeKeys(trackerItemId: id, keys: keys);
    }
    return id;
  }

  /// Makes an amal item a routine habit ([habit] true) or a habit an amal
  /// item again. Its ticks, times and reminder stay. A habit made from an
  /// amal item goes back to its old category (kept in its metadata as
  /// `habitFromCategoryId`) when that still exists.
  Future<void> setRoutineHabit(
    String trackerItemId, {
    required bool habit,
  }) async {
    final item = await _getTrackerItem(trackerItemId);
    if (item == null || item.deletedAt != null) return;
    final isHabit = item.section == TrackerSection.habit.value;
    if (isHabit == habit) return;
    if (habit && item.section != TrackerSection.dailyAmal.value) return;

    final metadata = ItemMetadataSync.decode(item.metadataJson);
    final String categoryId;
    if (habit) {
      metadata['habitFromCategoryId'] = item.categoryId;
      categoryId = await routineHabitCategoryId();
    } else {
      final from = metadata.remove('habitFromCategoryId');
      final visible = await getCategories(TrackerSection.dailyAmal);
      final back = visible.where((category) => category.id == from);
      categoryId = back.isNotEmpty
          ? back.first.id
          : visible.isNotEmpty
          ? visible.first.id
          : await createCategory(
              section: TrackerSection.dailyAmal,
              name: 'Amal',
              iconKey: 'checklist',
              colorToken: 'amal',
            );
    }
    final section = habit ? TrackerSection.habit : TrackerSection.dailyAmal;
    await _updateTrackerItemAndEnqueue(
      trackerItemId: trackerItemId,
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        section: section.value,
        categoryId: categoryId,
        metadataJson: Value(ItemMetadataSync.encode(metadata)),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
  }

  /// Gives item [trackerItemId] the name [title].
  Future<void> renameTrackerItem(String trackerItemId, String title) {
    final name = title.trim();
    return _updateTrackerItemAndEnqueue(
      trackerItemId: trackerItemId,
      validate: (existing) async {
        if (name.isEmpty) {
          throw ArgumentError.value(title, 'title', 'Must not be empty.');
        }
      },
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        title: name,
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
  }
}
