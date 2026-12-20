import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/data/leaderboard_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/domain/points_breakdown.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/domain/points_rules.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/presentation/leaderboard_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/presentation/points_breakdown_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/stats_models.dart';

import 'points_breakdown_fixtures.dart';

Future<AppLocalizations> _bn() =>
    AppLocalizations.delegate.load(const Locale('bn'));

LeaderboardDay _day(
  int d, {
  int points = 50,
  int max = 100,
  bool eligible = true,
  bool full = false,
  bool perfect = false,
  int month = 12,
}) => LeaderboardDay(
  day: DateTime(2026, month, d),
  points: points,
  maxPoints: max,
  eligible: eligible,
  allFard: full,
  allSunnah: full,
  perfect: perfect,
  fajrTakbir: false,
  parts: const {},
  isFinal: true,
);

DayPrayerRecord _prayer(
  String key, {
  String fard = 'prayed',
  String jamaat = 'congregation',
  String punct = 'on_time',
  DateTime? loggedAt,
}) => DayPrayerRecord(
  prayerName: key,
  displayNameKey: key,
  fardStatus: fard,
  punctualityStatus: punct,
  jamaatStatus: jamaat,
  sunnahBeforeStatus: 'prayed',
  sunnahAfterStatus: 'prayed',
  witrStatus: 'prayed',
  isJumuah: false,
  jumuahStatus: null,
  note: null,
  loggedAt: loggedAt,
  completedAt: null,
);

DayAmalRecord _amal(String title, {bool done = true, DateTime? at}) =>
    DayAmalRecord(
      trackerItemId: title,
      title: title,
      categoryName: null,
      iconKey: null,
      colorToken: null,
      trackerType: 'yes_no',
      completedValue: done ? 1 : 0,
      targetValue: 1,
      unit: null,
      isCompleted: done,
      isPartial: false,
      progress: done ? 1 : 0,
      note: null,
      loggedAt: at,
      completedAt: null,
    );

DayDhikrRecord _dhikr(String title, int count) => DayDhikrRecord(
  trackerItemId: title,
  title: title,
  categoryName: null,
  iconKey: null,
  colorToken: null,
  completedCount: count,
  targetCount: 100,
  sessionCount: 0,
  progress: 1,
  isCompleted: true,
  isPartial: false,
  unit: 'count',
  loggedAt: null,
  completedAt: null,
);

DayReadingRecord _reading(
  String title,
  String unit,
  double value, {
  String? category,
}) => DayReadingRecord(
  trackerItemId: title,
  title: title,
  categoryName: category,
  iconKey: null,
  colorToken: null,
  completedValue: value,
  targetValue: 10,
  unit: unit,
  pagesRead: null,
  minutesRead: null,
  progress: 1,
  isCompleted: true,
  isPartial: false,
  note: null,
  loggedAt: null,
  completedAt: null,
);

DayDetailReport _report({
  required List<DayPrayerRecord> prayers,
  List<DayAmalRecord> amals = const [],
  List<DayDhikrRecord> dhikrs = const [],
  List<DayReadingRecord> readings = const [],
}) => DayDetailReport(
  date: DateTime(2026, 12, 24),
  summary: const DayOverallSummary(
    overallProgress: 0,
    completedCount: 0,
    targetCount: 0,
    partialCount: 0,
    missedCount: 0,
    notMarkedCount: 0,
    statusCode: '',
  ),
  prayers: prayers,
  amals: amals,
  dhikrs: dhikrs,
  readings: readings,
  reflections: const [],
  kazaLogs: const [],
);

void main() {
  group('A prayer line is scored like the server', () {
    final cases =
        jsonDecode(
              File(
                'test/features/leaderboard/points_parity_cases.json',
              ).readAsStringSync(),
            )
            as List;
    for (final raw in cases) {
      final c = (raw as Map).cast<String, Object?>();
      test('lines add up: ${c['name']}', () {
        final input = PointsDayInput.fromJson(
          (c['input'] as Map).cast<String, Object?>(),
        );
        final score = scorePointsDay(input);
        var sum = 0;
        for (final key in pointsPrayerKeys) {
          final line = pointsPrayerLine(
            input.prayers.where((p) => p.key == key).firstOrNull ??
                PointsPrayerInput(key: key),
            female: input.female,
            split: input.split,
          );
          sum += line.points ?? 0;
        }
        expect(sum, score.fard);
      });
    }

    test('statuses: brother, sister, excused, marked late', () {
      PointsPrayerMark mark(
        PointsPrayerInput p, {
        bool female = false,
        bool split = true,
      }) => pointsPrayerLine(p, female: female, split: split).mark;

      expect(
        mark(
          const PointsPrayerInput(
            key: 'fajr',
            fard: 'prayed',
            jamaat: 'congregation',
            punctuality: 'on_time',
          ),
        ),
        PointsPrayerMark.takbirUla,
      );
      expect(
        mark(
          const PointsPrayerInput(
            key: 'fajr',
            fard: 'prayed',
            jamaat: 'congregation',
          ),
          split: false,
        ),
        PointsPrayerMark.jamaat,
      );
      expect(
        mark(
          const PointsPrayerInput(
            key: 'asr',
            fard: 'prayed',
            punctuality: 'on_time',
          ),
          female: true,
        ),
        PointsPrayerMark.awal,
      );
      final excused = pointsPrayerLine(
        const PointsPrayerInput(key: 'isha', fard: 'excused', witr: 'prayed'),
        female: true,
        split: false,
      );
      expect(excused.mark, PointsPrayerMark.excused);
      expect(excused.points, isNull);
      expect(excused.witr, isNull);
      final late = pointsPrayerLine(
        const PointsPrayerInput(
          key: 'maghrib',
          fard: 'prayed',
          jamaat: 'congregation',
          sunnahAfter: 'prayed',
          late: true,
        ),
        female: false,
        split: true,
      );
      expect(late.mark, PointsPrayerMark.markedLate);
      expect(late.points, 0);
      expect(late.sunnahDone, 0);
      expect(late.sunnahTotal, 1);
      expect(
        mark(const PointsPrayerInput(key: 'asr', fard: 'missed')),
        PointsPrayerMark.missed,
      );
      expect(
        mark(const PointsPrayerInput(key: 'asr')),
        PointsPrayerMark.notMarked,
      );
    });
  });

  group('Each part\'s maximum', () {
    test('the parts add up to the day\'s maximum', () {
      for (final day in fixtureServerDays()) {
        final sum = PointsCategory.values.fold(
          0,
          (n, c) => n + pointsMaxIn(day, c),
        );
        expect(sum, day.maxPoints, reason: '${day.day}');
      }
    });

    test('an old row without counts splits the same way', () {
      LeaderboardDay bare(int max) => LeaderboardDay(
        day: DateTime(2026, 12, 20),
        points: 0,
        maxPoints: max,
        eligible: true,
        allFard: false,
        allSunnah: false,
        perfect: false,
        fajrTakbir: false,
        parts: const {},
        isFinal: true,
      );
      // Five prayers with sunnah: 65 + 10 + 25.
      expect(pointsMaxIn(bare(100), PointsCategory.fard), 65);
      expect(pointsMaxIn(bare(100), PointsCategory.sunnah), 10);
      // Three prayers counted, no sunnah to pray: 39 + 0 + 25.
      expect(pointsMaxIn(bare(64), PointsCategory.fard), 39);
      expect(pointsMaxIn(bare(64), PointsCategory.sunnah), 0);
    });
  });

  group('The week\'s run bonus', () {
    test('five full days in a row earn +10; an excused day does not '
        'break the run', () {
      final bonus = pointsWeekBonuses([
        _day(26, full: true, perfect: true),
        _day(27, full: true, perfect: true),
        _day(28, eligible: false),
        _day(29, full: true),
        _day(30, full: true),
        _day(31, full: true),
      ]).single;
      expect(bonus.fullRun, 5);
      expect(bonus.fullEarned, isTrue);
      expect(bonus.perfectRun, 2);
      expect(bonus.perfectEarned, isFalse);
      expect(bonus.earned, PointsRules.weekStreakBonus);
    });

    test('a day that is not full breaks the run', () {
      final bonus = pointsWeekBonuses([
        _day(26, full: true),
        _day(27, full: true),
        _day(28, full: true),
        _day(29),
        _day(30, full: true),
        _day(31, full: true),
      ]).single;
      expect(bonus.fullRun, 3);
      expect(bonus.earned, 0);
    });

    test('weeks are Saturday to Friday and counted apart', () {
      final weeks = pointsWeekBonuses([
        for (var d = 21; d <= 25; d++) _day(d, full: true),
        _day(26, full: true),
      ]);
      expect(weeks.length, 2);
      expect(weeks.first.earned, PointsRules.weekStreakBonus);
      expect(weeks.last.earned, 0);
    });
  });

  group('Period totals', () {
    test('the total is the days\' points and the bonus, as the board', () {
      final days = [
        for (var d = 19; d <= 23; d++) _day(d, points: 80, full: true),
        _day(24, points: 30, eligible: false),
      ];
      final totals = PointsPeriodTotals.of(days);
      expect(totals.points, 400);
      expect(totals.maxPoints, 500);
      expect(totals.bonus, PointsRules.weekStreakBonus);
      expect(totals.total, 410);
      expect(totals.countedDays, 5);
      expect(totals.average, 80);
    });

    test('this week against the same days of last week only', () {
      final days = [
        for (var d = 19; d <= 25; d++) _day(d, points: 10),
        _day(26, points: 30),
        _day(27, points: 30),
      ];
      final compare = pointsWeekComparison(
        days,
        DateTime(2026, 12, 26),
        DateTime(2026, 12, 27),
      );
      expect(compare.days, 2);
      expect(compare.thisWeek, 60);
      // Saturday and Sunday of last week, not all seven days.
      expect(compare.lastWeek, 20);
    });
  });

  group('The phone\'s day, scored like the server', () {
    test('marks, amal, dhikr, target and Quran', () {
      final cutoff = pointsMarkCutoff(DateTime(2026, 12, 24));
      final local = buildPointsLocalDay(
        _report(
          prayers: [
            _prayer('fajr'),
            _prayer('dhuhr', jamaat: 'congregation_masbuq', punct: ''),
            _prayer('asr', jamaat: 'individual', punct: ''),
            _prayer('maghrib', fard: 'kaza'),
            // Marked after 5 am the next morning: no points.
            _prayer('isha', loggedAt: cutoff.add(const Duration(minutes: 1))),
          ],
          amals: [
            _amal('Use miswak'),
            _amal('Morning azkar'),
            _amal('Surah Mulk', done: false),
            // The member's own amal: no board points.
            _amal('Call my mother'),
          ],
          dhikrs: [
            _dhikr('Astaghfirullah', 600),
            _dhikr('Durood Shareef', 450),
          ],
          readings: [
            _reading('Quran 10 minutes', 'minutes', 30),
            _reading('Riyadus Salihin', 'pages', 10),
          ],
        ),
        female: false,
        split: true,
      );
      expect(local.prayers.map((p) => p.mark).toList(), [
        PointsPrayerMark.takbirUla,
        PointsPrayerMark.masbuq,
        PointsPrayerMark.alone,
        PointsPrayerMark.kaza,
        PointsPrayerMark.markedLate,
      ]);
      expect(local.score.fard, 13 + 10 + 8 + 3 + 0);
      expect(local.countedAmal, 2);
      expect(local.score.amal, 2);
      expect(local.amal.last.counts, isFalse);
      expect(local.dhikrTotal, 1050);
      expect(local.score.dhikr, 7);
      expect(local.istighfar + local.durood, 1050);
      expect(local.score.target, PointsRules.targetBonus);
      // Only the Quran item counts: 30 minutes = 3.
      expect(local.quran.length, 1);
      expect(local.score.quran, 3);
    });
  });

  group('The pages', () {
    Future<void> openBreakdown(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(pointsApp(home: const LeaderboardScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('leaderboard-breakdown-row')));
      await tester.pumpAndSettle();
    }

    testWidgets('the leaderboard page: name, both boards, the breakdown row', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(pointsApp(home: const LeaderboardScreen()));
      await tester.pumpAndSettle();
      final bn = await _bn();
      expect(find.textContaining('মুসাফির-২৭', findRichText: true), findsOne);
      expect(find.text(bn.leaderboardGlobal), findsOneWidget);
      expect(find.text('#১৮'), findsOneWidget);
      expect(find.text('২৫৬ জনের মধ্যে'), findsOneWidget);
      expect(find.text('৪৩১ পয়েন্ট'), findsOneWidget);
      expect(find.text(bn.leaderboardBoardFajr), findsOneWidget);
      expect(find.text('#৮'), findsOneWidget);
      expect(find.text(bn.pointsBreakdownTitle), findsOneWidget);
      expect(tester.takeException(), isNull);

      // The card opens the full board.
      await tester.tap(find.byKey(const ValueKey('leaderboard-card-brothers')));
      await tester.pumpAndSettle();
      expect(find.byType(LeaderboardBoardScreen), findsOneWidget);
    });

    testWidgets('a sister sees her board only, with her per cent', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        pointsApp(home: const LeaderboardScreen(), gender: PrayerGender.female),
      );
      await tester.pumpAndSettle();
      final bn = await _bn();
      expect(find.text(bn.leaderboardBoardSisters), findsOneWidget);
      expect(find.text(bn.leaderboardBoardFajr), findsNothing);
      expect(find.text('৮১.৫%'), findsOneWidget);
    });

    testWidgets('today: the server\'s total, its parts, one part open', (
      tester,
    ) async {
      await openBreakdown(tester);
      final bn = await _bn();
      final local = fixtureLocalDay();
      final s = local.score;
      expect(find.text(bn.pointsTodayPoints), findsOneWidget);
      expect(find.text('৬২/১০০'), findsOneWidget);
      expect(s.points, 62);
      expect(find.text('৪২/৬৫'), findsOneWidget);
      expect(find.text(bn.pointsLocalMismatch), findsNothing);

      await tester.tap(find.byKey(const ValueKey('points-category-fard')));
      await tester.pumpAndSettle();
      expect(find.text(bn.pointsMarkTakbirUla), findsOneWidget);
      expect(find.text('+১৩'), findsOneWidget);
      expect(find.text(bn.pointsMarkNotMarked), findsOneWidget);

      // Opening another part closes the first.
      await tester.tap(find.byKey(const ValueKey('points-category-amal')));
      await tester.pumpAndSettle();
      expect(find.text(bn.pointsMarkTakbirUla), findsNothing);
      expect(find.text('মিসওয়াক ব্যবহার'), findsOneWidget);
      // The member's own amal sits under "see all".
      await tester.ensureVisible(find.textContaining('সব দেখুন'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('সব দেখুন'));
      await tester.pumpAndSettle();
      expect(find.text('মায়ের খোঁজ নেওয়া'), findsOneWidget);
      expect(find.text(bn.pointsAmalNotOnBoard), findsOneWidget);

      // And a tap closes it again.
      await tester.ensureVisible(
        find.byKey(const ValueKey('points-category-amal')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('points-category-amal')));
      await tester.pumpAndSettle();
      expect(find.text('মিসওয়াক ব্যবহার'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a part this phone counts differently shows no line points', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        pointsApp(
          home: const PointsBreakdownScreen(),
          repository: FakePointsRepository(
            days: fixtureServerDays(todayMatches: false),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final bn = await _bn();
      expect(find.text(bn.pointsLocalMismatch), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('points-category-fard')));
      await tester.pumpAndSettle();
      expect(find.text(bn.pointsMarkTakbirUla), findsOneWidget);
      expect(find.text('+১৩'), findsNothing);
    });

    testWidgets('a day the server has not counted is not shown as zero', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        pointsApp(
          home: const PointsBreakdownScreen(),
          repository: FakePointsRepository(days: const []),
        ),
      );
      await tester.pumpAndSettle();
      final bn = await _bn();
      expect(find.text(bn.pointsNotYet), findsOneWidget);
      expect(find.text('০/১০০'), findsNothing);
    });

    testWidgets('a fully excused day is not counted', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        pointsApp(
          home: const PointsBreakdownScreen(),
          gender: PrayerGender.female,
          repository: FakePointsRepository(
            gender: PrayerGender.female,
            days: [_day(31, points: 0, max: 0, eligible: false)],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final bn = await _bn();
      expect(find.text(bn.pointsNotCounted), findsOneWidget);
      expect(find.text(bn.pointsByCategory), findsNothing);
    });

    testWidgets('a week: its total with the bonus, bars, days', (tester) async {
      await openBreakdown(tester);
      final bn = await _bn();
      await tester.tap(find.byKey(const ValueKey('points-period-week')));
      await tester.pumpAndSettle();
      final week = fixtureServerDays()
          .where((d) => !d.day.isBefore(DateTime(2026, 12, 26)))
          .toList();
      final totals = PointsPeriodTotals.of(week);
      expect(find.text(bn.pointsTotalPoints), findsOneWidget);
      expect(
        find.text(
          leaderboardDigitsForTest('${totals.points}/${totals.maxPoints}'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('points-bar-chart')), findsOneWidget);

      // A bar shows its day and opens it.
      await tester.tap(find.byKey(const ValueKey('points-bar-2026-12-30')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('points-bar-open-day')));
      await tester.pumpAndSettle();
      expect(find.text(bn.pointsDayPoints), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('month and all time lay out, with the streak card', (
      tester,
    ) async {
      await openBreakdown(tester);
      final bn = await _bn();
      await tester.tap(find.byKey(const ValueKey('points-period-month')));
      await tester.pumpAndSettle();
      expect(find.text(bn.pointsAverage), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('points-period-all')));
      await tester.pumpAndSettle();
      expect(find.text(bn.pointsBestWeek), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('points-streak')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const ValueKey('points-streak')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a period never goes past today', (tester) async {
      await openBreakdown(tester);
      final next = tester.widget<IconButton>(
        find.byKey(const ValueKey('points-period-next')),
      );
      expect(next.onPressed, isNull);
      await tester.tap(find.byKey(const ValueKey('points-period-previous')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('points-period-next')),
            )
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('English', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        pointsApp(
          home: const PointsBreakdownScreen(),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Points Breakdown'), findsOneWidget);
      expect(find.text("Today's points"), findsOneWidget);
      expect(find.text('Points by category'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final preset in AppThemePreset.values) {
      testWidgets('${preset.name}: both pages lay out, every part open', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          pointsApp(home: const LeaderboardScreen(), preset: preset),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(
          find.byKey(const ValueKey('leaderboard-breakdown-row')),
        );
        await tester.pumpAndSettle();
        for (final c in PointsCategory.values) {
          final row = find.byKey(ValueKey('points-category-${c.part}'));
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          await tester.tap(row);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: c.part);
        }
        for (final p in ['week', 'month', 'all']) {
          await _toTop(tester);
          await tester.tap(find.byKey(ValueKey('points-period-$p')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: p);
        }
      });
    }

    for (final (width, scale) in [(320.0, 1.3), (360.0, 1.5), (390.0, 2.0)]) {
      testWidgets('$width dp at ${scale}x text lays out', (tester) async {
        tester.view.physicalSize = Size(width * 3, 2400);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          pointsApp(home: const LeaderboardScreen(), textScale: scale),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('leaderboard-breakdown-row')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('leaderboard-breakdown-row')),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('points-category-fard')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('points-category-fard')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final p in ['week', 'month', 'all']) {
          await _toTop(tester);
          await tester.tap(find.byKey(ValueKey('points-period-$p')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: p);
        }
      });
    }
  });
}

Future<void> _toTop(WidgetTester tester) async {
  await tester.fling(
    find.byKey(const ValueKey('points-breakdown-list')),
    const Offset(0, 4000),
    4000,
  );
  await tester.pumpAndSettle();
}

/// Bangla digits, as the page writes them.
String leaderboardDigitsForTest(String text) => text.replaceAllMapped(
  RegExp('[0-9]'),
  (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)],
);
