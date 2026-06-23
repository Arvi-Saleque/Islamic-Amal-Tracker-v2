class NativeStrongAlarmSession {
  final String ruleId;
  final String occurrenceId;
  final String sessionToken;
  final String state;
  final String missionPhase;
  final int missionProgress;
  final String? missionSnapshot;
  final bool missionRequired;
  final String? missionType;
  final int? missionTarget;
  final String? missionDhikrText;
  final bool snoozeAllowed;
  final int snoozeCount;
  final int maxSnoozeCount;

  const NativeStrongAlarmSession({
    required this.ruleId,
    required this.occurrenceId,
    required this.sessionToken,
    required this.state,
    required this.missionPhase,
    required this.missionProgress,
    this.missionSnapshot,
    required this.missionRequired,
    this.missionType,
    this.missionTarget,
    this.missionDhikrText,
    required this.snoozeAllowed,
    required this.snoozeCount,
    required this.maxSnoozeCount,
  });

  static NativeStrongAlarmSession? tryParse(Map<Object?, Object?>? map) {
    if (map == null) return null;
    
    if (map['ruleId'] is! String || (map['ruleId'] as String).trim().isEmpty) return null;
    if (map['occurrenceId'] is! String || (map['occurrenceId'] as String).trim().isEmpty) return null;
    if (map['sessionToken'] is! String || (map['sessionToken'] as String).trim().isEmpty) return null;
    
    final ruleId = (map['ruleId'] as String).trim();
    final occurrenceId = (map['occurrenceId'] as String).trim();
    final sessionToken = (map['sessionToken'] as String).trim();

    final state = map['state'] is String ? map['state'] as String : 'RINGING';
    if (!const ['RINGING', 'MISSION_MUTED', 'DUA_MUTED', 'DISMISSED'].contains(state)) return null;

    final phase = map['missionPhase'] is String ? map['missionPhase'] as String : 'NONE';
    if (!const ['NONE', 'CHALLENGE', 'WAKE_UP_DUA'].contains(phase)) return null;

    final progress = map['missionProgress'] is num ? (map['missionProgress'] as num).toInt() : 0;
    if (progress < 0) return null;

    return NativeStrongAlarmSession(
      ruleId: ruleId,
      occurrenceId: occurrenceId,
      sessionToken: sessionToken,
      state: state,
      missionPhase: phase,
      missionProgress: progress,
      missionSnapshot: map['missionSnapshot'] is String ? map['missionSnapshot'] as String : null,
      missionRequired: map['missionRequired'] is bool ? map['missionRequired'] as bool : false,
      missionType: map['missionType'] is String ? map['missionType'] as String : null,
      missionTarget: map['missionTarget'] is num ? (map['missionTarget'] as num).toInt() : null,
      missionDhikrText: map['missionDhikrText'] is String ? map['missionDhikrText'] as String : null,
      snoozeAllowed: map['snoozeAllowed'] is bool ? map['snoozeAllowed'] as bool : true,
      snoozeCount: map['snoozeCount'] is num ? (map['snoozeCount'] as num).toInt() : 0,
      maxSnoozeCount: map['maxSnoozeCount'] is num ? (map['maxSnoozeCount'] as num).toInt() : 2,
    );
  }
}
