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
    
    final ruleId = map['ruleId'] as String?;
    final occurrenceId = map['occurrenceId'] as String?;
    final sessionToken = map['sessionToken'] as String?;
    
    if (ruleId == null || ruleId.trim().isEmpty) return null;
    if (occurrenceId == null || occurrenceId.trim().isEmpty) return null;
    if (sessionToken == null || sessionToken.trim().isEmpty) return null;

    return NativeStrongAlarmSession(
      ruleId: ruleId.trim(),
      occurrenceId: occurrenceId.trim(),
      sessionToken: sessionToken.trim(),
      state: map['state'] as String? ?? 'RINGING',
      missionPhase: map['missionPhase'] as String? ?? 'NONE',
      missionProgress: (map['missionProgress'] as num?)?.toInt() ?? 0,
      missionSnapshot: map['missionSnapshot'] as String?,
      missionRequired: map['missionRequired'] as bool? ?? false,
      missionType: map['missionType'] as String?,
      missionTarget: (map['missionTarget'] as num?)?.toInt(),
      missionDhikrText: map['missionDhikrText'] as String?,
      snoozeAllowed: map['snoozeAllowed'] as bool? ?? true,
      snoozeCount: (map['snoozeCount'] as num?)?.toInt() ?? 0,
      maxSnoozeCount: (map['maxSnoozeCount'] as num?)?.toInt() ?? 2,
    );
  }
}
