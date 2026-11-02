import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/daily_limits.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/focus_lock.dart';

void main() {
  test('missing or broken setting: off, no limits, medium', () {
    for (final raw in [null, '', 'x', '[]']) {
      final s = DailyLimitSettings.decode(raw);
      expect(s.on, isFalse);
      expect(s.hasLimits, isFalse);
      expect(s.total, isNull);
      expect(s.difficulty, StrictDifficulty.medium);
    }
  });

  test('apps and total: add, change, remove, clamp, round trip', () {
    final s = const DailyLimitSettings(on: true)
        .withApp('yt', 60)
        .withApp('fb', 1)
        .withApp('game', 2000)
        .withApp('game', null)
        .withTotal(90)
        .copyWith(difficulty: StrictDifficulty.soft);
    expect(s.apps, {'yt': 60, 'fb': dailyLimitMinMinutes});
    expect(s.total, 90);
    expect(s.hasLimits, isTrue);
    final back = DailyLimitSettings.decode(s.encode());
    expect(back.apps, s.apps);
    expect(back.total, 90);
    expect(back.difficulty, StrictDifficulty.soft);
    expect(back.withTotal(null).total, isNull);
    expect(back.withTotal(null).apps, s.apps);
    expect(DailyLimitSettings.decode('{"apps":{"a":9999,"":5,"b":"x"}}').apps, {
      'a': dailyLimitMaxMinutes,
    });
  });

  test('minutes left', () {
    expect(dailyLimitMinutesLeft(60, 0), 60);
    expect(dailyLimitMinutesLeft(60, 30 * 60000 + 1), 30);
    expect(dailyLimitMinutesLeft(60, 60 * 60000), 0);
    expect(dailyLimitMinutesLeft(60, 90 * 60000), 0);
  });
}
