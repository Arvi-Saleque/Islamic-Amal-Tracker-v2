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
        final slot = RoutineSlot.fromValue(item.routineSlot);
        if (slot != null) {
          grouped.putIfAbsent(slot, () => []).add(item);
        }
      }
      return grouped;
    });
  }
}
