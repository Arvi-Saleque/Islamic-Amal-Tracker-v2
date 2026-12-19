import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/domain/leaderboard_period.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/domain/points_rules.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';

void main() {
  group('Points parity with the server', () {
    // The same cases give these results from the server's
    // points_score_day (0087, checked on a local Postgres 16); a change to
    // either side has to change both.
    final cases =
        jsonDecode(
              File(
                'test/features/leaderboard/points_parity_cases.json',
              ).readAsStringSync(),
            )
            as List;
    for (final raw in cases) {
      final c = (raw as Map).cast<String, Object?>();
      test(c['name']! as String, () {
        final input = PointsDayInput.fromJson(
          (c['input'] as Map).cast<String, Object?>(),
        );
        final expected = (c['expected'] as Map).cast<String, Object?>();
        final score = scorePointsDay(input);
        expect(score.points, expected['points'], reason: 'points');
        expect(score.max, expected['max'], reason: 'max');
        expect(score.eligible, expected['eligible'], reason: 'eligible');
        expect(score.allFard, expected['all_fard'], reason: 'all_fard');
        expect(score.allSunnah, expected['all_sunnah'], reason: 'all_sunnah');
        expect(score.perfect, expected['perfect'], reason: 'perfect');
        expect(score.fajrTakbir, expected['fajr_takbir'], reason: 'fajr');
        expect(score.fard, expected['fard'], reason: 'fard');
        expect(score.sunnah, expected['sunnah'], reason: 'sunnah');
        expect(score.amal, expected['amal'], reason: 'amal');
        expect(score.dhikr, expected['dhikr'], reason: 'dhikr');
        expect(score.quran, expected['quran'], reason: 'quran');
        expect(score.target, expected['target'], reason: 'target');
      });
    }
  });

  group('Points rules', () {
    test('a full day is 100 and prayer is three quarters of it', () {
      expect(PointsRules.dayMax, 100);
      expect(PointsRules.fardMax + PointsRules.sunnahMax, 75);
    });

    test('no minus: a day of missed prayers is 0, not below', () {
      final score = scorePointsDay(
        PointsDayInput(
          female: false,
          prayers: [
            for (final key in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'])
              PointsPrayerInput(key: key, fard: 'missed'),
          ],
        ),
      );
      expect(score.points, 0);
      expect(score.eligible, isTrue);
    });

    test('other dhikr and amal cannot make up for five missed prayers', () {
      // The friend's example: User B misses all five but does everything
      // else; User A prays all five in jamaat from the first takbir.
      final b = scorePointsDay(
        const PointsDayInput(
          female: false,
          amal: 50,
          dhikr: 10000,
          target: 5000,
          quran: [PointsQuranInput(unit: 'juz', value: 5)],
        ),
      );
      final a = scorePointsDay(
        PointsDayInput(
          female: false,
          split: true,
          prayers: [
            for (final key in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'])
              PointsPrayerInput(
                key: key,
                fard: 'prayed',
                jamaat: 'congregation',
                punctuality: 'on_time',
              ),
          ],
        ),
      );
      expect(a.points, greaterThan(b.points));
    });

    test('badges at 3, 7, 10, 20, 40, 100 and 365 days', () {
      expect(PointsRules.badgeFor(2), 0);
      expect(PointsRules.badgeFor(3), 3);
      expect(PointsRules.badgeFor(39), 20);
      expect(PointsRules.badgeFor(400), 365);
      expect(PointsRules.nextBadgeAfter(0), 3);
      expect(PointsRules.nextBadgeAfter(40), 100);
      expect(PointsRules.nextBadgeAfter(365), isNull);
    });
  });

  group('Boards', () {
    test('a brother sees only brothers boards, a sister only hers', () {
      expect(boardsFor(PrayerGender.male), [
        LeaderboardBoard.brothers,
        LeaderboardBoard.fajr,
      ]);
      expect(boardsFor(PrayerGender.female), [LeaderboardBoard.sisters]);
      expect(boardsFor(PrayerGender.male), isNot(contains(LeaderboardBoard.sisters)));
      expect(
        boardsFor(PrayerGender.female),
        isNot(contains(LeaderboardBoard.brothers)),
      );
      expect(
        boardsFor(PrayerGender.female),
        isNot(contains(LeaderboardBoard.fajr)),
      );
      expect(boardsFor(null), isEmpty);
    });

    test('the week runs Saturday to Friday', () {
      // 2026-12-19 is a Saturday, 12-25 a Friday.
      expect(leaderboardWeekStart(DateTime(2026, 12, 19)), DateTime(2026, 12, 19));
      expect(leaderboardWeekStart(DateTime(2026, 12, 25)), DateTime(2026, 12, 19));
      expect(leaderboardWeekStart(DateTime(2026, 12, 26)), DateTime(2026, 12, 26));
      expect(leaderboardWeekStart(DateTime(2026, 12, 20)), DateTime(2026, 12, 19));
    });

    test('periods end today and start where they should', () {
      final today = DateTime(2027, 1, 14);
      expect(leaderboardRange(LeaderboardPeriod.week, today).from, DateTime(2027, 1, 9));
      expect(leaderboardRange(LeaderboardPeriod.month, today).from, DateTime(2027, 1, 1));
      expect(leaderboardRange(LeaderboardPeriod.allTime, today).from, leaderboardStartDate);
      final hijri = leaderboardRange(LeaderboardPeriod.hijriMonth, today);
      expect(hijri.to, today);
      expect(leaderboardHijriMonth(hijri.from), leaderboardHijriMonth(today));
      expect(
        leaderboardHijriMonth(hijri.from.subtract(const Duration(days: 1))),
        isNot(leaderboardHijriMonth(today)),
      );
    });
  });
}
