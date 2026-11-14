import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/routine_helpers.dart';

// What the routine page's Today tab shows (routine redesign, 2026-11-14):
// one time at a time, picked with the time chips.

/// The chip picked: a time ([routineChipId]) or [routineWholeDayChipId].
/// Null follows the clock (the running time, else the next one).
final routineSelectedChipProvider =
    NotifierProvider<RoutineSelectedChipController, String?>(
      RoutineSelectedChipController.new,
    );

class RoutineSelectedChipController extends Notifier<String?> {
  @override
  String? build() => null;

  /// Shows [chipId]; a new time starts with every kind and the done items
  /// folded.
  void select(String? chipId) {
    if (state == chipId) return;
    state = chipId;
    ref.read(routineCategoryFilterProvider.notifier).show(null);
    ref.read(routineShowDoneProvider.notifier).set(false);
  }
}

/// The kind of items shown in the picked time; null shows every kind.
final routineCategoryFilterProvider =
    NotifierProvider<RoutineCategoryFilterController, RoutineItemCategory?>(
      RoutineCategoryFilterController.new,
    );

class RoutineCategoryFilterController extends Notifier<RoutineItemCategory?> {
  @override
  RoutineItemCategory? build() => null;

  void show(RoutineItemCategory? category) {
    state = category;
    ref.read(routineShowDoneProvider.notifier).set(false);
  }
}

/// The done items of the picked time are unfolded.
final routineShowDoneProvider =
    NotifierProvider<RoutineShowDoneController, bool>(
      RoutineShowDoneController.new,
    );

class RoutineShowDoneController extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}
