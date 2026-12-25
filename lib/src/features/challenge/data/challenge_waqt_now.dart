import '../../../core/database/database_enums.dart';
import '../domain/amal_challenge.dart';

/// Where a prayer time of today's challenge sheet stands against the clock.
enum ChallengeWaqtPhase {
  /// Its time has passed (a later prayer time has started).
  earlier,

  /// The prayer time running now.
  now,

  /// Not started yet.
  later,

  /// No prayer times (no location yet): nothing is folded or dimmed.
  unknown,
}

/// Pure: each of [challengeWaqtSlots]' phase at [nowMinute] (minutes after
/// midnight), from the five prayers' [starts] in the same order (minutes
/// after midnight; null without prayer times). The prayer time running is
/// the last one that has started; before Fajr every time is still to come.
Map<RoutineSlot, ChallengeWaqtPhase> challengeWaqtPhases(
  List<int>? starts,
  int nowMinute,
) {
  if (starts == null || starts.length != challengeWaqtSlots.length) {
    return {
      for (final slot in challengeWaqtSlots) slot: ChallengeWaqtPhase.unknown,
    };
  }
  var current = -1;
  for (var index = 0; index < starts.length; index++) {
    if (starts[index] <= nowMinute) current = index;
  }
  return {
    for (var index = 0; index < challengeWaqtSlots.length; index++)
      challengeWaqtSlots[index]: index < current
          ? ChallengeWaqtPhase.earlier
          : index == current
          ? ChallengeWaqtPhase.now
          : ChallengeWaqtPhase.later,
  };
}

/// Pure: a prayer time's card is folded to one line ("ফজর · হয়ে গেছে ✓")
/// when it is done and not the time running now, unless the user opened
/// it ([opened] true) or folded it ([opened] false) by hand.
bool challengeWaqtFolded({
  required bool complete,
  required ChallengeWaqtPhase phase,
  bool? opened,
}) {
  if (opened != null) return !opened;
  return complete && phase != ChallengeWaqtPhase.now;
}
