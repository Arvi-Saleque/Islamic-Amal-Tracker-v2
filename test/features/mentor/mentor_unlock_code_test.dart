import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/mentor/domain/mentor.dart';
import 'package:islamic_amal_tracker_v2/src/features/mentor/domain/mentor_unlock_code.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/focus_lock.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/salah_lock.dart';

const _seed =
    '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

void main() {
  test('same codes as Kotlin', () {
    // Also checked in the Kotlin MentorUnlockCodeTest.
    expect(mentorUnlockCode(_seed, 0), '981562');
    expect(mentorUnlockCode(_seed, 1), '164622');
    expect(mentorUnlockCode(_seed, 5900000), '986126');
    expect(mentorUnlockCode(_seed, 5900001), '400953');
  });

  test('step, seconds left and a step of drift', () {
    final at = DateTime.fromMillisecondsSinceEpoch(5900000 * 300000 + 1000);
    expect(mentorCodeStep(at), 5900000);
    expect(mentorCodeSecondsLeft(at), 299);
    expect(mentorCodeMatches(['x', _seed], '986126', at), isTrue);
    expect(mentorCodeMatches([_seed], '400 953', at), isTrue);
    expect(mentorCodeMatches([_seed], '981562', at), isFalse);
    expect(mentorCodeMatches(const [], '986126', at), isFalse);
    expect(mentorCodeMatches([_seed], '98612', at), isFalse);
  });

  test('hard falls back to medium without a mentor code', () {
    expect(StrictDifficulty.fromValue('hard'), StrictDifficulty.hard);
    expect(
      StrictDifficulty.hard.effective(hasMentorCode: false),
      StrictDifficulty.medium,
    );
    expect(
      StrictDifficulty.hard.effective(hasMentorCode: true),
      StrictDifficulty.hard,
    );
    expect(
      StrictDifficulty.soft.effective(hasMentorCode: false),
      StrictDifficulty.soft,
    );
    final rule = StrictUnlockRule.of(StrictDifficulty.hard);
    expect(rule.mentorCode, isTrue);
    expect(rule.needsSentence, isFalse);
  });

  test('salah lock keeps medium or hard (no soft)', () {
    const s = SalahLockSettings(on: true, difficulty: StrictDifficulty.hard);
    expect(
      SalahLockSettings.decode(s.encode()).difficulty,
      StrictDifficulty.hard,
    );
    expect(
      SalahLockSettings.decode('{"on":true,"difficulty":"soft"}').difficulty,
      StrictDifficulty.medium,
    );
    expect(
      SalahLockSettings.decode('{"on":true}').difficulty,
      StrictDifficulty.medium,
    );
  });

  test('hard mode turned off raises an alert', () {
    final today = DateTime(2026, 11, 10);
    final alerts = mentorAlerts([
      MentorDaySummary(day: today, locksOn: 2, hardLocks: 0),
      MentorDaySummary(day: DateTime(2026, 11, 9), locksOn: 2, hardLocks: 2),
    ], today);
    expect(alerts.map((a) => a.kind), [MentorAlertKind.hardOff]);
    final summary = MentorDaySummary.fromPayload(today, {
      'locks': {'on': 2, 'hard': 1},
    });
    expect(summary.hardLocks, 1);
  });
}
