import '../../../core/database/database_enums.dart';

/// One counted amal of a challenge: a dhikr (by its canonical key,
/// `DhikrL10nHelper.canonicalItemTitleKey`) read [perTime] times in each of
/// [slots], or, with no [slots], [perTime] times a day at any time.
class ChallengeDhikr {
  const ChallengeDhikr({
    required this.key,
    required this.perTime,
    this.slots = const [],
  });

  final String key;
  final int perTime;
  final List<RoutineSlot> slots;

  /// Read at any time of the day (no routine times).
  bool get anyTime => slots.isEmpty;

  /// What a full day needs.
  int get dayTarget => anyTime ? perTime : perTime * slots.length;

  /// The most a day counts (the owner, 2026-12-11): a dhikr in routine
  /// times exactly its target (3 + 3, 7 + 7: "fixed"); an any-time one
  /// (Istighfar, Durood) "as many as one reads", up to
  /// [challengeAnyTimeDayMax] against typing mistakes. The server
  /// (`challenges.rules`, migration 0081) has the same numbers.
  int get dayMax => anyTime ? challengeAnyTimeDayMax : dayTarget;
}

/// See [ChallengeDhikr.dayMax].
const challengeAnyTimeDayMax = 10000;

/// A week-long amal challenge (Niyamah's paper sheet, now in the app;
/// 2026-12-04, the owner). The whole definition lives here: a later week
/// is a new [AmalChallenge] with a new [id].
class AmalChallenge {
  const AmalChallenge({
    required this.id,
    required this.start,
    required this.days,
    required this.dhikr,
    DateTime? boardStart,
  }) : _boardStart = boardStart;

  /// Also the synced setting key's suffix (`challenge.<id>`) and the
  /// server's challenge id.
  final String id;

  /// The first day (a calendar day).
  final DateTime start;
  final int days;
  final List<ChallengeDhikr> dhikr;

  final DateTime? _boardStart;

  /// The server's `starts_on` when it is earlier than [start] (week 1 began
  /// again on 12 Dec; the server kept 10 Dec for builds up to 4110). The
  /// leaderboard's day flags start there.
  DateTime get boardStart => _boardStart ?? start;

  /// Days of the server's day flags before [start].
  int get boardDaysBefore {
    final from = DateTime(boardStart.year, boardStart.month, boardStart.day);
    final to = DateTime(start.year, start.month, start.day);
    final days = to.difference(from).inDays;
    return days > 0 ? days : 0;
  }

  DateTime dayAt(int index) =>
      DateTime(start.year, start.month, start.day + index);

  DateTime get lastDay => dayAt(days - 1);

  /// 0-based day of [date], or null outside the challenge.
  int? indexOf(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final index = day
        .difference(DateTime(start.year, start.month, start.day))
        .inDays;
    return index >= 0 && index < days ? index : null;
  }

  /// The card shows from a few days before the start until a week after.
  bool showsOn(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(start.subtract(const Duration(days: 4))) &&
        !day.isAfter(lastDay.add(const Duration(days: 7)));
  }
}

const _morningEvening = [RoutineSlot.afterFajr, RoutineSlot.afterMaghrib];

/// Niyamah amal challenge week 1: no prayers in this first version;
/// Istighfar and Durood 100 a day or more at any time; morning and evening:
/// three Quls 3, Allahumma ajirni 7, Bismillahilladhi 3, Hasbiyallahu 7.
/// Began 10 Dec (1 Rajab); started again on 12 Dec for 5 days, 12-16 Dec,
/// with the counting fix (the owner, 2026-12-11). The server keeps
/// `starts_on` 10 Dec and counts from 12 Dec (`counts_from`, 0081).
final niyamahChallenge = AmalChallenge(
  id: 'niyamah_2026_12',
  start: DateTime(2026, 12, 12),
  days: 5,
  boardStart: DateTime(2026, 12, 10),
  dhikr: const [
    ChallengeDhikr(key: 'astaghfirullah', perTime: 100),
    ChallengeDhikr(key: 'durood_shareef', perTime: 100),
    ChallengeDhikr(key: 'three_quls', perTime: 3, slots: _morningEvening),
    ChallengeDhikr(key: 'allahumma_ajirni', perTime: 7, slots: _morningEvening),
    ChallengeDhikr(key: 'bismillahilladhi', perTime: 3, slots: _morningEvening),
    ChallengeDhikr(key: 'hasbiyallahu', perTime: 7, slots: _morningEvening),
  ],
);

/// Join settings of earlier challenges, removed when the user joins
/// (the owner, 2026-12-06: the 6-12 Dec week never ran).
const oldChallengeIds = ['niyamah_w1'];

/// The challenge running or about to run (null when none).
AmalChallenge? currentAmalChallenge(DateTime today) =>
    niyamahChallenge.showsOn(today) ? niyamahChallenge : null;

/// The next challenge's start: Amal Challenge 2 begins at Fajr on 18 Rajab,
/// 27 Dec 2026 (the owner, 2026-12-24; first announced as 24 Dec). Its
/// rules come with the build that defines it; until then the Home card and
/// the "what's new" popup say when, with a countdown to that day's Fajr.
final nextAmalChallengeStart = DateTime(2026, 12, 27);

/// The Hijri day of [nextAmalChallengeStart] as announced (18 Rajab), kept
/// fixed so a phone's Hijri adjustment never shows another day.
const nextAmalChallengeHijriDay = 18;

/// Rajab, 1-based like `AppDateFormatter.hijriMonthNamesBengali`.
const nextAmalChallengeHijriMonth = 7;

/// The time left until [start], split for the countdown (null once it has
/// passed).
({int days, int hours, int minutes, int seconds})? challengeCountdownParts(
  DateTime now,
  DateTime start,
) {
  final left = start.difference(now);
  if (left <= Duration.zero) return null;
  return (
    days: left.inDays,
    hours: left.inHours % 24,
    minutes: left.inMinutes % 60,
    seconds: left.inSeconds % 60,
  );
}

/// Whether the next challenge's start is still to be announced on [today]
/// (up to and on its first day).
bool nextAmalChallengeAnnounced(DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  return !day.isAfter(nextAmalChallengeStart);
}

/// Item title keys that count as a challenge dhikr besides its own key: the
/// item Durood reminders make is called "Durood" / "দরুদ"
/// (`onboardingItemDurood`).
const challengeKeyAliases = {
  'durood': 'durood_shareef',
  'দরুদ': 'durood_shareef',
};

/// The challenge key of a dhikr item's canonical title key.
String challengeKeyOf(String canonicalTitleKey) =>
    challengeKeyAliases[canonicalTitleKey] ?? canonicalTitleKey;

/// How one day of the challenge went.
class ChallengeDay {
  const ChallengeDay({
    required this.date,
    required this.dhikrCounts,
    required this.challenge,
  });

  final DateTime date;

  /// Day count per dhikr key.
  final Map<String, int> dhikrCounts;
  final AmalChallenge challenge;

  int countOf(String key) => dhikrCounts[key] ?? 0;

  bool dhikrDone(ChallengeDhikr dhikr) => countOf(dhikr.key) >= dhikr.dayTarget;

  bool get complete => challenge.dhikr.every(dhikrDone);

  /// Dhikr done, of [totalParts].
  int get partsDone => challenge.dhikr.where(dhikrDone).length;

  int get totalParts => challenge.dhikr.length;

  /// Every counted dhikr of the day (the leaderboard's tie-break).
  int get totalCount =>
      challenge.dhikr.fold(0, (sum, dhikr) => sum + countOf(dhikr.key));
}
