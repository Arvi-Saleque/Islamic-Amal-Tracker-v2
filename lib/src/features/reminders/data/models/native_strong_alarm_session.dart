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
  final int? muteDeadlineAtMillis;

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
    this.muteDeadlineAtMillis,
  });

  static NativeStrongAlarmSession? tryParse(Map<Object?, Object?>? map) {
    if (map == null) return null;

    if (map['ruleId'] is! String || (map['ruleId'] as String).trim().isEmpty) {
      return null;
    }
    if (map['occurrenceId'] is! String ||
        (map['occurrenceId'] as String).trim().isEmpty) {
      return null;
    }
    if (map['sessionToken'] is! String ||
        (map['sessionToken'] as String).trim().isEmpty) {
      return null;
    }

    final ruleId = (map['ruleId'] as String).trim();
    final occurrenceId = (map['occurrenceId'] as String).trim();
    final sessionToken = (map['sessionToken'] as String).trim();

    final stateStr = map['state'];
    if (stateStr is! String ||
        !const [
          'RINGING',
          'MISSION_MUTED',
          'MISSION_RINGING',
          'DUA_MUTED',
          'DUA_RINGING',
          'DISMISSED',
          'SNOOZED',
        ].contains(stateStr)) {
      return null;
    }

    final phaseStr = map['missionPhase'];
    if (phaseStr is! String ||
        !const ['NONE', 'CHALLENGE', 'WAKE_UP_DUA'].contains(phaseStr)) {
      return null;
    }

    // Validate state/phase combinations
    if (stateStr == 'RINGING' && phaseStr != 'NONE') return null;
    if ((stateStr == 'MISSION_MUTED' || stateStr == 'MISSION_RINGING') &&
        phaseStr != 'CHALLENGE') {
      return null;
    }
    if ((stateStr == 'DUA_MUTED' || stateStr == 'DUA_RINGING') &&
        phaseStr != 'WAKE_UP_DUA') {
      return null;
    }
    // Terminal states (DISMISSED, SNOOZED) can have any phase (whichever they ended at).

    if (map['missionRequired'] is! bool) return null;
    if (map['snoozeAllowed'] is! bool) return null;
    if (map['snoozeCount'] is! num) return null;
    if (map['maxSnoozeCount'] is! num) return null;

    final missionRequired = map['missionRequired'] as bool;
    final snoozeAllowed = map['snoozeAllowed'] as bool;
    final snoozeCount = (map['snoozeCount'] as num).toInt();
    final maxSnoozeCount = (map['maxSnoozeCount'] as num).toInt();

    final progress = map['missionProgress'] is num
        ? (map['missionProgress'] as num).toInt()
        : 0;
    if (progress < 0) return null;
    if (snoozeCount < 0) return null;
    if (maxSnoozeCount < 0) return null;

    final missionType = map['missionType'] is String
        ? (map['missionType'] as String).trim()
        : null;
    final missionTarget = map['missionTarget'] is num
        ? (map['missionTarget'] as num).toInt()
        : null;

    if (missionRequired) {
      if (missionType == null || missionType.isEmpty) return null;
      // Typing missions do not have a missionTarget
      if (missionType != 'typing' &&
          (missionTarget == null || missionTarget <= 0)) {
        return null;
      }
    }

    return NativeStrongAlarmSession(
      ruleId: ruleId,
      occurrenceId: occurrenceId,
      sessionToken: sessionToken,
      state: stateStr,
      missionPhase: phaseStr,
      missionProgress: progress,
      missionSnapshot: map['missionSnapshot'] is String
          ? map['missionSnapshot'] as String
          : null,
      missionRequired: missionRequired,
      missionType: missionType,
      missionTarget: missionTarget,
      missionDhikrText: map['missionDhikrText'] is String
          ? map['missionDhikrText'] as String
          : null,
      snoozeAllowed: snoozeAllowed,
      snoozeCount: snoozeCount,
      maxSnoozeCount: maxSnoozeCount,
      muteDeadlineAtMillis: map['muteDeadlineAtMillis'] is num
          ? (map['muteDeadlineAtMillis'] as num).toInt()
          : null,
    );
  }
}
