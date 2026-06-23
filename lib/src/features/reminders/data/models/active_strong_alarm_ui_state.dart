import '../reminder_occurrence_metadata.dart';
import 'native_strong_alarm_session.dart';

class ActiveStrongAlarmUiState {
  final NativeStrongAlarmTrigger trigger;
  final NativeStrongAlarmSession? missionSession;

  const ActiveStrongAlarmUiState({
    required this.trigger,
    this.missionSession,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is ActiveStrongAlarmUiState &&
        other.trigger == trigger &&
        other.missionSession == missionSession;
  }

  @override
  int get hashCode => trigger.hashCode ^ missionSession.hashCode;
}
