import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/presentation/providers/home_date_provider.dart';
import '../domain/amal_challenge.dart';
import 'challenge_handle.dart';
import 'challenge_server.dart';

/// Screenshot build switch: `--dart-define=CHALLENGE_PREVIEW=true` shows made
/// up days (as if today were day 6) on the card and the 7-day page. Nothing
/// is written; a normal build never sets it. Never for Play.
const kChallengePreview = bool.fromEnvironment('CHALLENGE_PREVIEW');

/// The day the challenge screens treat as today.
final challengeTodayProvider = Provider<DateTime>((ref) {
  final today = ref.watch(todayDateProvider);
  return kChallengePreview ? niyamahChallenge.dayAt(5) : today;
});

/// Made-up days 1-6 for [kChallengePreview].
List<ChallengeDay> challengePreviewDays(AmalChallenge challenge) {
  Map<String, int> full([Map<String, int> change = const {}]) => {
    for (final dhikr in challenge.dhikr) dhikr.key: dhikr.dayTarget,
    ...change,
  };
  final data = <Map<String, int>>[
    full(),
    full({'astaghfirullah': 230}),
    full({'durood_shareef': 80}),
    full(),
    full(),
    {
      'astaghfirullah': 120,
      'durood_shareef': 60,
      'three_quls': 3,
      'allahumma_ajirni': 7,
      'bismillahilladhi': 3,
    },
  ];
  return [
    for (final (index, counts) in data.indexed)
      ChallengeDay(
        date: challenge.dayAt(index),
        dhikrCounts: counts,
        challenge: challenge,
      ),
  ];
}

/// Made-up leaderboard for [kChallengePreview].
const challengePreviewLeaderboard = [
  ChallengeLeaderboardRow(
    rank: 1,
    handle: 'উম্মে মারইয়াম',
    daysComplete: 6,
    total: 1820,
    isMe: false,
  ),
  ChallengeLeaderboardRow(
    rank: 2,
    handle: 'abdullah_99',
    daysComplete: 5,
    total: 1610,
    isMe: false,
  ),
  ChallengeLeaderboardRow(
    rank: 3,
    handle: 'আব্দুর রহমান',
    daysComplete: 4,
    total: 1503,
    isMe: true,
  ),
  ChallengeLeaderboardRow(
    rank: 4,
    handle: 'Sumaiya',
    daysComplete: 4,
    total: 1302,
    isMe: false,
  ),
  ChallengeLeaderboardRow(
    rank: 5,
    handle: 'hasan.bd',
    daysComplete: 3,
    total: 990,
    isMe: false,
  ),
];

/// In a [kChallengePreview] build the join lives only in memory (the owner,
/// 2026-12-06: "save nothing, it is only for the video"): no setting, no
/// dhikr items, nothing to the server. Holds the chosen name once joined.
class ChallengePreviewJoin extends Notifier<String?> {
  @override
  String? build() => null;

  void join(String handle) => state = normalizeChallengeHandle(handle);
}

final challengePreviewJoinProvider =
    NotifierProvider<ChallengePreviewJoin, String?>(ChallengePreviewJoin.new);

/// The join sheet's name check in a preview build: the same rules, and the
/// made-up leaderboard's other names count as taken (to show that message).
ChallengeHandleProblem? challengePreviewClaim(String handle) {
  final local = checkChallengeHandle(handle);
  if (local != null) return local;
  final name = normalizeChallengeHandle(handle).toLowerCase();
  final taken = challengePreviewLeaderboard.any(
    (row) => !row.isMe && row.handle.toLowerCase() == name,
  );
  return taken ? ChallengeHandleProblem.taken : null;
}
