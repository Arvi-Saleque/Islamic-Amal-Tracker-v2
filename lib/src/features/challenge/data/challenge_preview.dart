import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/presentation/providers/home_date_provider.dart';
import '../domain/amal_challenge.dart';
import 'challenge_handle.dart';
import 'challenge_server.dart';

/// Screenshot build switch: `--dart-define=CHALLENGE_PREVIEW=true` shows made
/// up days (as if today were day 6) on the card and the 7-day page. A normal
/// build never sets it. Never for Play.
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

/// Made-up leaderboard for [kChallengePreview]: 128 people, the user 73rd
/// with the made-up days above (4 complete, day 3 short, day 6 running);
/// 41 missed no day before day 6. [myHandle] names the user's row.
List<ChallengeLeaderboardRow> challengePreviewBoard({String? myHandle}) {
  const names = [
    'উম্মে মারইয়াম',
    'abdullah_99',
    'নুসাইবা',
    'Sumaiya',
    'hasan.bd',
    'তাহমিদ',
    'rafi_ahmed',
    'আয়েশা',
    'mahdi.k',
    'ফাতিমা',
    'Arif',
    'সাকিব',
    'নুসরাত',
    'ibrahim.k',
    'মাহমুদ',
    'Farhana',
    'yusuf_bd',
    'হুমায়রা',
    'Tanvir',
    'জান্নাত',
    'omar.f',
    'রুকাইয়া',
    'hamza07',
    'খাদিজা',
    'রুমানা',
  ];
  const me = 73;
  final rows = <ChallengeLeaderboardRow>[];
  for (var place = 1; place <= 128; place++) {
    final List<bool> flags;
    final int total;
    if (place <= 15) {
      flags = const [true, true, true, true, true, true, false];
      total = 2070 - place * 5;
    } else if (place <= 41) {
      flags = const [true, true, true, true, true, false, false];
      total = 1980 - (place - 15) * 9;
    } else if (place < me) {
      flags = [for (var day = 0; day < 7; day++) day < 5 && day != place % 5];
      total = 1740 - (place - 41) * 7;
    } else if (place == me) {
      flags = const [true, true, false, true, true, false, false];
      total = 1503;
    } else if (place <= 100) {
      flags = [for (var day = 0; day < 7; day++) day < 4 && day != place % 4];
      total = 1480 - (place - me) * 11;
    } else {
      final done = place <= 115 ? 2 : 1;
      flags = [for (var day = 0; day < 7; day++) day < done];
      total = 1100 - (place - 100) * 19;
    }
    final name = names[(place - 1) % names.length];
    rows.add(
      ChallengeLeaderboardRow(
        rank: place,
        place: place,
        handle: place == me
            ? (myHandle ?? 'আব্দুর রহমান')
            : place <= names.length
            ? name
            : '$name ${place ~/ names.length + 1}',
        daysComplete: flags.where((done) => done).length,
        total: total,
        isMe: place == me,
        dayFlags: flags,
      ),
    );
  }
  return rows;
}

/// In a [kChallengePreview] build the join is real on the phone (dhikr
/// items, the name and join settings, synced with the account), but the
/// challenge server is never called: no name claim, no join, no day reports,
/// so the user is not on the real leaderboard (the owner, 2026-12-06).
/// The days and the leaderboard on screen stay the made-up ones above.

/// The join sheet's name check in a preview build: the same rules, and the
/// made-up leaderboard's other names count as taken (to show that message).
ChallengeHandleProblem? challengePreviewClaim(String handle) {
  final local = checkChallengeHandle(handle);
  if (local != null) return local;
  final name = normalizeChallengeHandle(handle).toLowerCase();
  final taken = challengePreviewBoard().any(
    (row) => !row.isMe && row.handle.toLowerCase() == name,
  );
  return taken ? ChallengeHandleProblem.taken : null;
}
