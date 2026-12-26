// The tester's "see it as users will" switch (the owner, 2026-12-26):
// challenge 2 shown as if it had started today, only before its start,
// with nothing sent.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/amal_challenge_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_handle.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_leaderboard.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_date_provider.dart';

void main() {
  final dayBefore = amalChallenge2.start.subtract(const Duration(days: 1));

  group('when the switch applies', () {
    test('only on, only challenge 2, only before its start', () {
      expect(
        challengeLiveViewApplies(amalChallenge2, dayBefore, on: true),
        isTrue,
      );
      expect(
        challengeLiveViewApplies(amalChallenge2, dayBefore, on: false),
        isFalse,
      );
      expect(
        challengeLiveViewApplies(
          amalChallenge2,
          amalChallenge2.start,
          on: true,
        ),
        isFalse,
      );
      expect(
        challengeLiveViewApplies(niyamahChallenge, dayBefore, on: true),
        isFalse,
      );
    });

    test('the shown challenge starts today; the real one is untouched', () {
      final container = ProviderContainer(
        overrides: [todayDateProvider.overrideWithValue(dayBefore)],
      );
      addTearDown(container.dispose);
      expect(
        container.read(challengeShownProvider(amalChallenge2.id)),
        same(amalChallenge2),
      );
      container.read(challengeLiveViewProvider.notifier).set(true);
      final shown = container.read(challengeShownProvider(amalChallenge2.id))!;
      expect(shown.start, dayBefore);
      expect(shown.indexOf(dayBefore), 0);
      expect(shown.days, amalChallenge2.days);
      expect(shown.groupParts, amalChallenge2.groupParts);
      expect(amalChallenge2.start, DateTime(2026, 12, 27));
    });

    test('from the start day everyone, the tester too, sees the real one', () {
      final container = ProviderContainer(
        overrides: [todayDateProvider.overrideWithValue(amalChallenge2.start)],
      );
      addTearDown(container.dispose);
      container.read(challengeLiveViewProvider.notifier).set(true);
      expect(
        container.read(challengeShownProvider(amalChallenge2.id)),
        same(amalChallenge2),
      );
    });
  });

  group('the day-1 board', () {
    test('the tester among made-up people, in board order', () {
      final rows = challengeLiveViewBoard(
        myHandle: 'tester',
        myPoints: 60,
        myDayDone: false,
      );
      expect(rows, hasLength(13));
      expect(rows.where((row) => row.isMe).single.handle, 'tester');
      // Ties share a rank, as the server's rank().
      expect(rows[0].rank, 1);
      expect(rows[2].rank, 1);
      expect(rows[3].rank, 4);
      final me = rows.indexWhere((row) => row.isMe);
      expect(rows[me - 1].total, greaterThanOrEqualTo(60));
      expect(rows[me + 1].total, lessThanOrEqualTo(60));
    });

    test('a full day puts the tester with the leaders', () {
      final me = challengeLiveViewBoard(
        myHandle: 'tester',
        myPoints: 100,
        myDayDone: true,
      ).singleWhere((row) => row.isMe);
      expect(me.rank, 1);
      expect(me.daysComplete, 1);
    });

    test('the board reads no server while the switch applies', () async {
      // No database here: the tester's own day and name are given.
      final container = ProviderContainer(
        overrides: [
          todayDateProvider.overrideWithValue(dayBefore),
          challengeShownDaysProvider(
            amalChallenge2.id,
          ).overrideWithValue(const AsyncValue.data(<ChallengeDay>[])),
          challengeHandleProvider.overrideWith((ref) => Stream.value('me')),
          challengeGroupProvider.overrideWith((ref, id) => Stream.value(null)),
        ],
      );
      addTearDown(container.dispose);
      container.read(challengeLiveViewProvider.notifier).set(true);
      final source = container.read(
        challengeLeaderboardSourceProvider(amalChallenge2.id),
      );
      expect(source, isA<MemoryChallengeLeaderboardSource>());
      expect((await source.summary()).people, 13);
    });
  });

  test('the join list reads as for someone new: only prayers are there', () {
    expect(
      challengeJoinStatesAsNew({
        'astaghfirullah': true,
        'miswak': true,
        'fard': true,
        'jamaat': true,
        'quran': false,
      }),
      {
        'astaghfirullah': false,
        'miswak': false,
        'fard': true,
        'jamaat': true,
        'quran': false,
      },
    );
  });
}
