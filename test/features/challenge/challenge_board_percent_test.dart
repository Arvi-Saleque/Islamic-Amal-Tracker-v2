// Challenge 2's board: each person's share of the days so far, simpler
// rows whose day bars open on a tap (the owner's plan, 2026-12-24).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_leaderboard.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_preview.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_server.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/presentation/challenge_leaderboard_view.dart';

class _Source implements ChallengeLeaderboardSource {
  _Source(this.rows);

  final List<ChallengeLeaderboardRow> rows;

  @override
  Future<List<ChallengeLeaderboardRow>> page({
    required int offset,
    required int limit,
    String search = '',
    bool noMiss = false,
  }) async => rows.skip(offset).take(limit).toList();

  @override
  Future<List<ChallengeLeaderboardRow>> aroundMe({int radius = 1}) async =>
      rows.where((row) => row.isMe).toList();

  @override
  Future<ChallengeLeaderboardSummary> summary() async =>
      ChallengeLeaderboardSummary(
        people: rows.length,
        noMissPeople: 0,
        total: 0,
      );
}

void main() {
  test('days so far: 0 before, today included, all after', () {
    final c = amalChallenge2;
    expect(challengeDaysSoFar(c, DateTime(2026, 12, 26)), 0);
    expect(challengeDaysSoFar(c, DateTime(2026, 12, 27)), 1);
    expect(challengeDaysSoFar(c, DateTime(2026, 12, 29, 21)), 3);
    expect(challengeDaysSoFar(c, DateTime(2027, 1, 5)), 7);
  });

  test('the share is the points of the days so far, rounded down', () {
    expect(challengeBoardPercent(0, 3), 0);
    expect(challengeBoardPercent(255, 3), 85);
    expect(challengeBoardPercent(299, 3), 99);
    expect(challengeBoardPercent(700, 7), 100);
    expect(challengeBoardPercent(50, 0), 0);
  });

  testWidgets('rows show the share; a tap opens the days', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final rows = [
      for (var rank = 1; rank <= 5; rank++)
        ChallengeLeaderboardRow(
          rank: rank,
          handle: 'pothik_$rank',
          daysComplete: 3 - (rank > 2 ? 1 : 0),
          total: 300 - rank * 15,
          isMe: rank == 5,
          dayFlags: const [true, true, false],
        ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          challengeTodayProvider.overrideWithValue(DateTime(2026, 12, 29)),
          challengeLeaderboardSourceProvider.overrideWith(
            (ref, id) => _Source(rows),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          home: Scaffold(
            body: ChallengeLeaderboardView(challenge: amalChallenge2),
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // Rank 4: 240 points over 3 days = 80%.
    expect(find.byKey(const ValueKey('challenge-board-percent-4')), findsOne);
    expect(find.text('৮০%'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('challenge-board-row-4')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('challenge-board-row-days')), findsOne);
    expect(tester.takeException(), isNull);
  });
}
