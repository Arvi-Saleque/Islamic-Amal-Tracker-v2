import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../home/presentation/providers/home_date_provider.dart';
import '../widgets/routine_helpers.dart';
import 'routine_focus_provider.dart';

// What the routine page's Today tab shows (routine redesign, 2026-11-14):
// one time at a time, picked with the time chips.

/// The chip picked: a time ([routineChipId]) or [routineWholeDayChipId].
/// Null follows the clock (the running time, else the next one).
///
/// A pick does not last for ever (routine review #6, 2026-11-18): it is
/// dropped when the page closes (autoDispose), when the day changes, and
/// when the clock moves on to another time ([followClock]); then the page
/// follows the clock again.
final routineSelectedChipProvider =
    NotifierProvider.autoDispose<RoutineSelectedChipController, String?>(
      RoutineSelectedChipController.new,
    );

class RoutineSelectedChipController extends Notifier<String?> {
  /// The chip the clock picked when the user picked [state].
  String? _clockChipAtPick;

  @override
  String? build() {
    // A new day starts without a pick.
    ref.watch(todayDateProvider);
    _clockChipAtPick = null;
    return null;
  }

  /// Shows [chipId] ([clockChipId]: the chip the clock picks now); a new
  /// time starts with every kind and the done items folded. A pending
  /// request from Home's card is done with (routine review #5).
  void select(String? chipId, {String? clockChipId}) {
    ref.read(routineFocusRequestProvider.notifier).clear();
    _clockChipAtPick = clockChipId;
    if (state == chipId) return;
    state = chipId;
    ref.read(routineCategoryFilterProvider.notifier).show(null);
    ref.read(routineShowDoneProvider.notifier).set(false);
  }

  /// The clock picks [clockChipId] now: once it is another time than when
  /// the user picked, the pick is dropped.
  void followClock(String? clockChipId) {
    if (state == null || clockChipId == _clockChipAtPick) return;
    _clockChipAtPick = null;
    state = null;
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
