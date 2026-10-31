import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/routine_time_key.dart';
import '../../day_planner/data/day_planner_repository.dart';
import '../../day_planner/domain/plan_block_time.dart';
import '../../tracker/data/tracker_repository.dart';
import '../domain/routine_time.dart';

final routineTimesRepositoryProvider = Provider<RoutineTimesRepository>((ref) {
  return RoutineTimesRepository(
    ref.watch(appDatabaseProvider),
    planner: ref.watch(dayPlannerRepositoryProvider),
    tracker: ref.watch(trackerRepositoryProvider),
  );
});

/// Reading and changing routine times. The times live in `plan_blocks`
/// (through [DayPlannerRepository]) and which items are in which time in
/// `tracker_items.routine_slot` (through the key API of
/// [TrackerRepository]); this class only joins them, it stores nothing of
/// its own. See docs/notes/time_system_design.md, part 5.
class RoutineTimesRepository {
  RoutineTimesRepository(
    this._db, {
    required DayPlannerRepository planner,
    required TrackerRepository tracker,
  }) : _planner = planner,
       _tracker = tracker;

  final AppDatabase _db;
  final DayPlannerRepository _planner;
  final TrackerRepository _tracker;

  /// Every routine time (built-in ones with the user's changes, then the
  /// user's own), live.
  Stream<List<RoutineTime>> watchTimes() =>
      _planner.watchRoutineTimeRules().map(resolveRoutineTimes);

  /// Active items by routine time; unknown keys are kept.
  Stream<Map<RoutineTimeKey, List<TrackerItem>>> watchItemsByTime() =>
      _tracker.watchItemsByTimeKey();

  /// Adds a built-in time to the routine, or changes its window. Without
  /// [start], [end] and [repeat] it gets its default window (adding a time
  /// again after removing it starts from the default). [title] is the
  /// time's translated name, stored only for older app versions.
  Future<String> pinBuiltin(
    RoutineSlot slot, {
    required String title,
    PlanTimePoint? start,
    PlanTimePoint? end,
    PlanRepeat? repeat,
  }) {
    final base = builtinRoutineTimeDefaults[slot]!;
    return _planner.pinBuiltinTime(
      builtinKey: slot.value,
      title: title,
      start: start ?? base.start,
      end: end ?? base.end,
      repeat: repeat ?? base.repeat,
    );
  }

  /// Takes a built-in time back to its default and out of the routine
  /// list. Its items keep the time, so it still shows while anything is in
  /// it (the UI asks first).
  Future<void> unpinBuiltin(RoutineSlot slot) =>
      _planner.unpinBuiltinTime(slot.value);

  /// Deletes the user's own time [blockId]: in one transaction every item
  /// leaves it (with its order and target there; items with no other time
  /// move to "any time"), then the block is deleted. Past counts stay.
  /// Returns how many items left it. The time's reminder is removed by the
  /// caller (`removeBlockReminder`).
  Future<int> deleteCustomTime(String blockId) {
    return _db.transaction(() async {
      final rule = await _planner.ruleById(blockId);
      if (rule == null) return 0;
      if (rule.builtinKey != null) {
        throw ArgumentError.value(
          blockId,
          'blockId',
          'is a built-in time; use unpinBuiltin',
        );
      }
      final moved = await _tracker.removeTimeKeyFromAllItems(
        RoutineTimeKey.custom(rule.remoteId ?? rule.id),
      );
      await _planner.deleteBlock(blockId);
      return moved;
    });
  }
}
