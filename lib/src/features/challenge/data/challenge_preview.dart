import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_enums.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../domain/amal_challenge.dart';

/// Screenshot build switch: `--dart-define=CHALLENGE_PREVIEW=true` shows made
/// up days (as if today were day 6) on the card and the 7-day page. Nothing
/// is written; a normal build never sets it. Never for Play.
const kChallengePreview = bool.fromEnvironment('CHALLENGE_PREVIEW');

/// The day the challenge screens treat as today.
final challengeTodayProvider = Provider<DateTime>((ref) {
  final today = ref.watch(todayDateProvider);
  return kChallengePreview ? niyamahWeek1.dayAt(5) : today;
});

/// Made-up days 1-6 for [kChallengePreview].
List<ChallengeDay> challengePreviewDays(AmalChallenge challenge) {
  ChallengePrayerMark mark(String name, FardStatus status) =>
      ChallengePrayerMark(
        prayerName: name,
        fardStatus: status.value,
        isJumuah: false,
        jumuahStatus: JumuahStatus.notMarked.value,
      );
  List<ChallengePrayerMark> prayers(Map<String, FardStatus> special) => [
    for (final name in challengePrayerNames)
      mark(name, special[name] ?? FardStatus.prayed),
  ];
  Map<String, int> full([Map<String, int> change = const {}]) => {
    for (final dhikr in challenge.dhikr) dhikr.key: dhikr.dayTarget,
    ...change,
  };
  final data = <(List<ChallengePrayerMark>, Map<String, int>)>[
    (prayers({}), full()),
    (prayers({'asr': FardStatus.kaza}), full({'astaghfirullah': 230})),
    (prayers({'isha': FardStatus.missed}), full({'durood_shareef': 180})),
    (prayers({}), full()),
    (prayers({'fajr': FardStatus.kaza}), full({'hasbiyallahu': 7})),
    (
      [
        mark('fajr', FardStatus.prayed),
        const ChallengePrayerMark(
          prayerName: 'dhuhr',
          fardStatus: 'not_marked',
          isJumuah: true,
          jumuahStatus: 'prayed_jumuah',
        ),
      ],
      {
        'astaghfirullah': 120,
        'durood_shareef': 80,
        'three_quls': 6,
        'allahumma_ajirni': 7,
        'bismillahilladhi': 3,
      },
    ),
  ];
  return [
    for (final (index, (marks, counts)) in data.indexed)
      challengeDayOf(
        challenge: challenge,
        date: challenge.dayAt(index),
        prayers: marks,
        dhikrCounts: counts,
      ),
  ];
}
