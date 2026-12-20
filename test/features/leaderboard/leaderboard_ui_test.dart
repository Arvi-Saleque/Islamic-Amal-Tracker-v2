import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_date_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/application/leaderboard_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/data/leaderboard_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/domain/leaderboard_period.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/presentation/leaderboard_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/presentation/stats_leaderboard_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';

import 'points_breakdown_fixtures.dart';

/// A server that answers like 0087 for one member and records which boards
/// the app asked for.
class _FakeRepository implements LeaderboardRepository {
  _FakeRepository({required this.gender, this.joined = true});

  final PrayerGender gender;
  final bool joined;
  final asked = <LeaderboardBoard>{};

  LeaderboardRow _row(
    int place,
    String code,
    double score, {
    bool me = false,
  }) => LeaderboardRow(
    place: place,
    score: score,
    points: score.round(),
    provisional: false,
    badge: me ? 7 : 0,
    handle: code == 'H' ? 'Abdullah' : null,
    code: code,
    isMe: me,
  );

  void _check(LeaderboardBoard board) {
    asked.add(board);
    // The server refuses the other gender's boards (0087).
    if (!boardsFor(gender).contains(board)) {
      throw const LeaderboardException(LeaderboardProblem.offline);
    }
  }

  @override
  Future<LeaderboardStatus> status(PrayerGender? g) async => joined
      ? LeaderboardStatus(
          joined: true,
          gender: gender,
          code: 'ME123',
          bestStreak: 8,
          currentStreak: 5,
          badge: 7,
        )
      : LeaderboardStatus.notJoined;

  @override
  Future<void> refreshMe() async {}

  @override
  Future<LeaderboardSummary> summary(
    LeaderboardBoard board,
    DateTime from,
    DateTime to,
  ) async {
    _check(board);
    return LeaderboardSummary(
      people: 25,
      me: _row(
        3,
        'ME123',
        board == LeaderboardBoard.sisters ? 86.5 : 420,
        me: true,
      ),
      top: [_row(1, 'H', 500), _row(2, 'AB12C', 450)],
    );
  }

  @override
  Future<List<LeaderboardRow>> page(
    LeaderboardBoard board,
    DateTime from,
    DateTime to, {
    int offset = 0,
    int limit = 20,
  }) async {
    _check(board);
    return [
      _row(1, 'H', 500),
      _row(2, 'AB12C', 450),
      _row(2, 'ZZ99X', 450),
      _row(4, 'ME123', 420, me: true),
    ];
  }

  @override
  Future<List<LeaderboardDay>> myDays(DateTime from, DateTime to) async => [
    LeaderboardDay(
      day: DateTime(2026, 12, 19),
      points: 80,
      maxPoints: 100,
      eligible: true,
      allFard: true,
      allSunnah: false,
      perfect: false,
      fajrTakbir: true,
      parts: const {
        'fard': 60,
        'sunnah': 8,
        'amal': 4,
        'dhikr': 5,
        'quran': 3,
        'target': 0,
      },
      isFinal: false,
    ),
  ];

  @override
  Future<LeaderboardStatus> join(PrayerGender gender, LeaderboardMode mode) =>
      status(gender);

  @override
  Future<LeaderboardStatus> setMode(LeaderboardMode mode) => status(gender);

  @override
  Future<void> leave() async {}
}

Widget _app({
  required Widget child,
  AppThemePreset preset = AppThemePreset.iamLight,
  bool signedIn = true,
  PrayerGender? gender = PrayerGender.male,
  _FakeRepository? repository,
}) => ProviderScope(
  overrides: [
    leaderboardEnabledProvider.overrideWithValue(true),
    leaderboardSignedInProvider.overrideWithValue(signedIn),
    leaderboardGenderProvider.overrideWithValue(gender),
    todayDateProvider.overrideWithValue(DateTime(2026, 12, 19)),
    leaderboardRepositoryProvider.overrideWithValue(
      repository ?? _FakeRepository(gender: gender ?? PrayerGender.male),
    ),
    leaderboardLocalDayProvider.overrideWith(
      (ref, day) => Stream.value(fixtureLocalDay()),
    ),
  ],
  child: MaterialApp(
    locale: const Locale('bn'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromPreset(preset),
    themeAnimationDuration: Duration.zero,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

Future<AppLocalizations> _bn() =>
    AppLocalizations.delegate.load(const Locale('bn'));

void main() {
  testWidgets('switched off: the card takes no room', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [leaderboardEnabledProvider.overrideWithValue(false)],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: StatsLeaderboardCard()),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('stats-leaderboard-card')), findsNothing);
  });

  testWidgets('signed out: asks to sign in', (tester) async {
    await tester.pumpWidget(
      _app(child: const StatsLeaderboardCard(), signedIn: false),
    );
    await tester.pump();
    final bn = await _bn();
    expect(find.text(bn.leaderboardSignInBody), findsOneWidget);
  });

  testWidgets('no ভাই / বোন yet: a tap asks which', (tester) async {
    await tester.pumpWidget(
      _app(child: const StatsLeaderboardCard(), gender: null),
    );
    await tester.pump();
    final bn = await _bn();
    expect(find.text(bn.leaderboardGenderBody), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('stats-leaderboard-card')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('prayer-gender.male')), findsOneWidget);
    expect(find.byKey(const ValueKey('prayer-gender.female')), findsOneWidget);
  });

  testWidgets('a brother sees the brothers boards only', (tester) async {
    final repository = _FakeRepository(gender: PrayerGender.male);
    await tester.pumpWidget(
      _app(child: const StatsLeaderboardCard(), repository: repository),
    );
    await tester.pumpAndSettle();
    final bn = await _bn();
    expect(find.text(bn.leaderboardBoardBrothers), findsOneWidget);
    expect(find.text(bn.leaderboardBoardFajr), findsOneWidget);
    expect(find.text(bn.leaderboardBoardSisters), findsNothing);
    expect(find.text('২৫ জনের মধ্যে #৩'), findsWidgets);
    expect(repository.asked, isNot(contains(LeaderboardBoard.sisters)));
  });

  testWidgets('a sister sees the sisters board only', (tester) async {
    final repository = _FakeRepository(gender: PrayerGender.female);
    await tester.pumpWidget(
      _app(
        child: const StatsLeaderboardCard(),
        gender: PrayerGender.female,
        repository: repository,
      ),
    );
    await tester.pumpAndSettle();
    final bn = await _bn();
    expect(find.text(bn.leaderboardBoardSisters), findsOneWidget);
    expect(find.text(bn.leaderboardBoardBrothers), findsNothing);
    expect(find.text(bn.leaderboardBoardFajr), findsNothing);
    expect(find.text('৮৬.৫%'), findsOneWidget);
    expect(repository.asked, {LeaderboardBoard.sisters});
  });

  testWidgets('not joined: the card offers to join', (tester) async {
    await tester.pumpWidget(
      _app(
        child: const StatsLeaderboardCard(),
        repository: _FakeRepository(gender: PrayerGender.male, joined: false),
      ),
    );
    await tester.pumpAndSettle();
    final bn = await _bn();
    expect(find.text(bn.leaderboardJoinBody), findsOneWidget);
  });

  testWidgets('the board: equal places, an "i" with the board rules', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(child: const SizedBox()));
    final context = tester.element(find.byType(SizedBox).first);
    openLeaderboard(context);
    await tester.pumpAndSettle();
    final bn = await _bn();
    expect(find.text(bn.leaderboardBoardSisters), findsNothing);

    // The brothers' card opens the full board.
    await tester.tap(find.byKey(const ValueKey('leaderboard-card-brothers')));
    await tester.pumpAndSettle();
    // Two members on the same points share #২; the next is #৪.
    expect(find.text('#২'), findsNWidgets(2));
    expect(find.text('#৪'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('leaderboard-board-rules-info')),
    );
    await tester.pumpAndSettle();
    expect(find.text(bn.leaderboardRulesTitle), findsOneWidget);
    expect(find.text(bn.leaderboardRuleFardBrother), findsOneWidget);
    expect(find.text(bn.leaderboardRuleFardSister), findsNothing);
  });

  testWidgets('a sister\'s rules never show the brothers rule', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(child: const SizedBox(), gender: PrayerGender.female),
    );
    openLeaderboard(tester.element(find.byType(SizedBox).first));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('leaderboard-rules-info')));
    await tester.pumpAndSettle();
    final bn = await _bn();
    expect(find.text(bn.leaderboardRuleFardSister), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(bn.leaderboardRuleSisterBody),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text(bn.leaderboardRuleSisterBody), findsOneWidget);
    expect(find.text(bn.leaderboardRuleFardBrother), findsNothing);
    expect(find.text(bn.leaderboardRuleFajrBody), findsNothing);
  });

  for (final preset in AppThemePreset.values) {
    testWidgets('${preset.name}: card, page and points breakdown lay out', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(child: const StatsLeaderboardCard(), preset: preset),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      openLeaderboard(tester.element(find.byType(StatsLeaderboardCard)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final bn = await _bn();
      await tester.tap(find.byKey(const ValueKey('leaderboard-breakdown-row')));
      await tester.pumpAndSettle();
      expect(find.text(bn.pointsByCategory), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('large text (1.3x) still lays out', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: _app(child: const StatsLeaderboardCard()),
      ),
    );
    await tester.pumpAndSettle();
    openLeaderboard(tester.element(find.byType(StatsLeaderboardCard)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
