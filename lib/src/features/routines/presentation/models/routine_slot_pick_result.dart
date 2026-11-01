import '../../../../core/database/routine_time_key.dart';

/// The time picked in the "when" dialog (null = no routine time).
class RoutineSlotPickResult {
  const RoutineSlotPickResult(this.slot);

  final RoutineTimeKey? slot;
}
