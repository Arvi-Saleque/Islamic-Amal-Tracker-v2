import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/presentation/providers/home_date_provider.dart';
import '../domain/amal_challenge.dart';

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
    full({'hasbiyallahu': 7}),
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
