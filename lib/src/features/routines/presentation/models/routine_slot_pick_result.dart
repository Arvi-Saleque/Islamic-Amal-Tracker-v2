import '../../../../core/database/routine_time_key.dart';

/// The routine times picked in the "when" dialog (empty: no routine time).
/// An item can be in several times (a dua after Fajr and after Maghrib).
class RoutineSlotPickResult {
  const RoutineSlotPickResult(this.keys);

  final List<RoutineTimeKey> keys;

  /// The first picked time (null: none).
  RoutineTimeKey? get slot => keys.isEmpty ? null : keys.first;
}
