import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_waqt_now.dart';

void main() {
  // Fajr 5:10, Dhuhr 12:00, Asr 15:40, Maghrib 17:20, Isha 18:40.
  const starts = [310, 720, 940, 1040, 1120];

  test('the last prayer time that has started runs now', () {
    final phases = challengeWaqtPhases(starts, 16 * 60);
    expect(phases[RoutineSlot.afterFajr], ChallengeWaqtPhase.earlier);
    expect(phases[RoutineSlot.afterDhuhr], ChallengeWaqtPhase.earlier);
    expect(phases[RoutineSlot.afterAsr], ChallengeWaqtPhase.now);
    expect(phases[RoutineSlot.afterMaghrib], ChallengeWaqtPhase.later);
    expect(phases[RoutineSlot.afterIsha], ChallengeWaqtPhase.later);
  });

  test('before Fajr every time is still to come', () {
    final phases = challengeWaqtPhases(starts, 60);
    expect(phases.values.toSet(), {ChallengeWaqtPhase.later});
  });

  test('without prayer times nothing is folded or dimmed', () {
    final phases = challengeWaqtPhases(null, 600);
    expect(phases.values.toSet(), {ChallengeWaqtPhase.unknown});
  });

  test('a done time folds unless it runs now or was opened', () {
    expect(
      challengeWaqtFolded(complete: true, phase: ChallengeWaqtPhase.earlier),
      isTrue,
    );
    expect(
      challengeWaqtFolded(complete: true, phase: ChallengeWaqtPhase.now),
      isFalse,
    );
    expect(
      challengeWaqtFolded(complete: false, phase: ChallengeWaqtPhase.earlier),
      isFalse,
    );
    expect(
      challengeWaqtFolded(
        complete: true,
        phase: ChallengeWaqtPhase.earlier,
        opened: true,
      ),
      isFalse,
    );
    expect(
      challengeWaqtFolded(
        complete: false,
        phase: ChallengeWaqtPhase.now,
        opened: false,
      ),
      isTrue,
    );
  });
}
