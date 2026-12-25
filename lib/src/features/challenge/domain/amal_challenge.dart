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
    this.groupParts = const {},
  }) : _boardStart = boardStart;

  /// Also the synced setting key's suffix (`challenge.<id>`) and the
  /// server's challenge id.
  final String id;

  /// The first day (a calendar day).
  final DateTime start;
  final int days;
  final List<ChallengeDhikr> dhikr;

  /// Challenge 2 on: what each group's day holds, with points (the dhikr
  /// above are counted as parts too). Empty for challenge 1.
  final Map<ChallengeGroup, List<ChallengePart>> groupParts;

  /// Brothers and sisters have their own amal, points and boards.
  bool get grouped => groupParts.isNotEmpty;

  /// [group]'s parts (both groups' share the dhikr and miswak).
  List<ChallengePart> partsOf(ChallengeGroup group) =>
      groupParts[group] ?? const [];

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

/// Brothers or sisters: challenge 2's two sets of amal and two boards.
enum ChallengeGroup {
  brother('brother'),
  sister('sister');

  const ChallengeGroup(this.value);

  /// The server's `challenge_participants.grp`.
  final String value;
}

ChallengeGroup? challengeGroupFromValue(String? value) => switch (value) {
  'brother' => ChallengeGroup.brother,
  'sister' => ChallengeGroup.sister,
  _ => null,
};

/// One counted part of a challenge 2 day: a count toward [target] (at most
/// [max] counted) worth [points], partly for part of the target. With
/// [altKey] (sisters' Quran: read 5 minutes or listen 10) the better of the
/// two counts. The server (`challenges.rules`, migration 0092) has the same
/// numbers.
class ChallengePart {
  const ChallengePart({
    required this.key,
    required this.target,
    required this.max,
    required this.points,
    this.altKey,
    this.altTarget,
  });

  final String key;
  final int target;
  final int max;
  final int points;
  final String? altKey;
  final int? altTarget;

  int _clamp(int value, int most) =>
      value < 0 ? 0 : (value > most ? most : value);

  /// 0..1 of the part done, from the day's [counts].
  double share(Map<String, int> counts) {
    final own = _clamp(counts[key] ?? 0, max);
    var ratio = (own > target ? target : own) / (target < 1 ? 1 : target);
    final alt = altKey;
    final altGoal = altTarget;
    if (alt != null && altGoal != null) {
      final other = _clamp(counts[alt] ?? 0, max);
      final altRatio =
          (other > altGoal ? altGoal : other) / (altGoal < 1 ? 1 : altGoal);
      if (altRatio > ratio) ratio = altRatio;
    }
    return ratio;
  }

  bool done(Map<String, int> counts) => share(counts) >= 1;
}

/// A day's points (whole points, rounded down like the server) and whether
/// every part reached its target (100 points).
({int points, bool complete}) scoreChallengeDay(
  List<ChallengePart> parts,
  Map<String, int> counts,
) {
  var points = 0.0;
  var complete = parts.isNotEmpty;
  for (final part in parts) {
    final share = part.share(counts);
    points += part.points * share;
    if (share < 1) complete = false;
  }
  return (points: (points + 0.000001).floor(), complete: complete);
}

/// The five prayer times of challenge 2's rows, in order.
const challengeWaqtSlots = [
  RoutineSlot.afterFajr,
  RoutineSlot.afterDhuhr,
  RoutineSlot.afterAsr,
  RoutineSlot.afterMaghrib,
  RoutineSlot.afterIsha,
];

/// Challenge 2's miswak item key of each prayer time (one amal each, so a
/// time's tick is its own; the amal page's "মিসওয়াক (ফজর)" ...).
const challengeMiswakKeys = {
  RoutineSlot.afterFajr: 'miswak_fajr',
  RoutineSlot.afterDhuhr: 'miswak_dhuhr',
  RoutineSlot.afterAsr: 'miswak_asr',
  RoutineSlot.afterMaghrib: 'miswak_maghrib',
  RoutineSlot.afterIsha: 'miswak_isha',
};

/// A sister's dua and dhikr (10 minutes) item key of each prayer time: one
/// amal each on the amal page, a tick, like the miswak (the owner,
/// 2026-12-25; it was one dhikr card before, [challengeWaqtDuaKey]).
const challengeWaqtDuaKeys = {
  RoutineSlot.afterFajr: 'waqt_dua_fajr',
  RoutineSlot.afterDhuhr: 'waqt_dua_dhuhr',
  RoutineSlot.afterAsr: 'waqt_dua_asr',
  RoutineSlot.afterMaghrib: 'waqt_dua_maghrib',
  RoutineSlot.afterIsha: 'waqt_dua_isha',
};

/// Tag keys of challenge 2's items besides its dhikr. [challengeWaqtDuaKey]
/// is the old dhikr card of a sister's dua (build 4123 to 4124): put away
/// on the next start, the five amal of [challengeWaqtDuaKeys] count now.
const challengeWaqtDuaKey = 'waqt_dua';
const challengeQuranKey = 'quran';
const challengeQuranListenKey = 'quran_listen';

const _commonParts = [
  ChallengePart(key: 'astaghfirullah', target: 500, max: 10000, points: 15),
  ChallengePart(key: 'durood_shareef', target: 500, max: 10000, points: 15),
  ChallengePart(key: 'three_quls', target: 6, max: 6, points: 5),
  ChallengePart(key: 'allahumma_ajirni', target: 14, max: 14, points: 5),
  ChallengePart(key: 'bismillahilladhi', target: 6, max: 6, points: 5),
  ChallengePart(key: 'hasbiyallahu', target: 14, max: 14, points: 5),
  ChallengePart(key: 'miswak', target: 5, max: 5, points: 10),
];

/// Amal Challenge 2 (the owner, 2026-12-24): 27 Dec 2026 from Fajr to
/// 2 Jan 2027, 100 points a day. Everyone (60): Istighfar and Durood 500
/// each at any time (15 each), the four morning and evening dhikr (5
/// each), miswak at the five prayers (10). Brothers (40): the five fard
/// (15), in jamaat in at least three (15), Quran 5 minutes (10). Sisters
/// (40): each prayer time prayed, or ten minutes of her own dua and dhikr
/// at that time (25); Quran 5 minutes read or 10 minutes listened (15).
final amalChallenge2 = AmalChallenge(
  id: 'amal2_2026_12',
  start: DateTime(2026, 12, 27),
  days: 7,
  dhikr: const [
    ChallengeDhikr(key: 'astaghfirullah', perTime: 500),
    ChallengeDhikr(key: 'durood_shareef', perTime: 500),
    ChallengeDhikr(key: 'three_quls', perTime: 3, slots: _morningEvening),
    ChallengeDhikr(key: 'allahumma_ajirni', perTime: 7, slots: _morningEvening),
    ChallengeDhikr(key: 'bismillahilladhi', perTime: 3, slots: _morningEvening),
    ChallengeDhikr(key: 'hasbiyallahu', perTime: 7, slots: _morningEvening),
  ],
  groupParts: const {
    ChallengeGroup.brother: [
      ..._commonParts,
      ChallengePart(key: 'fard', target: 5, max: 5, points: 15),
      ChallengePart(key: 'jamaat', target: 3, max: 5, points: 15),
      ChallengePart(key: challengeQuranKey, target: 5, max: 600, points: 10),
    ],
    ChallengeGroup.sister: [
      ..._commonParts,
      ChallengePart(key: 'waqt', target: 5, max: 5, points: 25),
      ChallengePart(
        key: challengeQuranKey,
        target: 5,
        max: 600,
        points: 15,
        altKey: challengeQuranListenKey,
        altTarget: 10,
      ),
    ],
  },
);

/// The challenges the app knows, by id.
AmalChallenge? amalChallengeById(String id) => switch (id) {
  'niyamah_2026_12' => niyamahChallenge,
  'amal2_2026_12' => amalChallenge2,
  _ => null,
};

/// Join settings of earlier challenges, removed when the user joins
/// (the owner, 2026-12-06: the 6-12 Dec week never ran).
const oldChallengeIds = ['niyamah_w1'];

/// The challenge running or about to run (null when none). Challenge 2
/// shows from a few days before its start; challenge 1 only until then.
AmalChallenge? currentAmalChallenge(DateTime today) {
  if (amalChallenge2.showsOn(today)) return amalChallenge2;
  return niyamahChallenge.showsOn(today) ? niyamahChallenge : null;
}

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
    this.group,
  });

  final DateTime date;

  /// Day count per dhikr key; for challenge 2 every part's count (prayers,
  /// miswak, Quran minutes too).
  final Map<String, int> dhikrCounts;
  final AmalChallenge challenge;

  /// Challenge 2: whose parts count (null: not chosen yet).
  final ChallengeGroup? group;

  List<ChallengePart> get _parts =>
      group == null ? const [] : challenge.partsOf(group!);

  int countOf(String key) => dhikrCounts[key] ?? 0;

  bool dhikrDone(ChallengeDhikr dhikr) => countOf(dhikr.key) >= dhikr.dayTarget;

  bool get complete => challenge.grouped
      ? scoreChallengeDay(_parts, dhikrCounts).complete
      : challenge.dhikr.every(dhikrDone);

  /// Challenge 2's points of the day (0-100).
  int get points => scoreChallengeDay(_parts, dhikrCounts).points;

  /// Parts done, of [totalParts].
  int get partsDone => challenge.grouped
      ? _parts.where((part) => part.done(dhikrCounts)).length
      : challenge.dhikr.where(dhikrDone).length;

  int get totalParts =>
      challenge.grouped ? _parts.length : challenge.dhikr.length;

  /// Every counted dhikr of the day (the leaderboard's tie-break); for
  /// challenge 2 the day's points.
  int get totalCount => challenge.grouped
      ? points
      : challenge.dhikr.fold(0, (sum, dhikr) => sum + countOf(dhikr.key));
}

/// One part of a challenge 2 day that is not done yet, and how much is
/// left of it ("ইস্তিগফার, ৭৫ বার"). [altLeft] is a sister's Quran:
/// minutes still to read, or [altLeft] minutes still to listen.
class ChallengeLeft {
  const ChallengeLeft({required this.part, required this.left, this.altLeft});

  final ChallengePart part;
  final int left;
  final int? altLeft;
}

/// Pure: the parts of a day still short of their target, in the parts'
/// order, with what is left of each (the owner, 2026-12-25: "আজকের বাকি
/// আমল", the app works it out itself).
List<ChallengeLeft> challengeLeftToday(
  List<ChallengePart> parts,
  Map<String, int> counts,
) {
  int leftOf(int target, int count) =>
      count >= target ? 0 : target - (count < 0 ? 0 : count);
  return [
    for (final part in parts)
      if (!part.done(counts))
        ChallengeLeft(
          part: part,
          left: leftOf(part.target, counts[part.key] ?? 0),
          altLeft: part.altKey == null || part.altTarget == null
              ? null
              : leftOf(part.altTarget!, counts[part.altKey!] ?? 0),
        ),
  ];
}

/// The day after a challenge 2's last day on, until its card goes away,
/// asks once which amal to keep (the owner, 2026-12-25: "চ্যালেঞ্জ শেষে
/// অভ্যাস ধরে রাখা"). Pure.
bool challengeHabitsWindow(AmalChallenge challenge, DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  return challenge.grouped &&
      day.isAfter(challenge.lastDay) &&
      challenge.showsOn(day);
}

/// The amal the end screen offers to keep in the daily routine.
enum ChallengeHabit {
  istighfar,
  durood,
  morningEvening,
  quran,
  miswak,

  /// A sister's dua and dhikr at each prayer time (sisters only).
  waqtDua,
}

/// What the end screen offers to [group], in its order.
List<ChallengeHabit> challengeHabitsFor(ChallengeGroup group) => [
  ChallengeHabit.istighfar,
  ChallengeHabit.durood,
  ChallengeHabit.morningEvening,
  ChallengeHabit.quran,
  ChallengeHabit.miswak,
  if (group == ChallengeGroup.sister) ChallengeHabit.waqtDua,
];

/// The challenge item keys (dhikr keys and challenge 2's extra keys) a
/// habit stands for.
List<String> challengeHabitKeys(ChallengeHabit habit) => switch (habit) {
  ChallengeHabit.istighfar => const ['astaghfirullah'],
  ChallengeHabit.durood => const ['durood_shareef'],
  ChallengeHabit.morningEvening => const [
    'three_quls',
    'allahumma_ajirni',
    'bismillahilladhi',
    'hasbiyallahu',
  ],
  ChallengeHabit.quran => const [challengeQuranKey, challengeQuranListenKey],
  ChallengeHabit.miswak => challengeMiswakKeys.values.toList(),
  ChallengeHabit.waqtDua => challengeWaqtDuaKeys.values.toList(),
};

/// Days of [challenge] so far on [today], today included: 0 before the
/// start, all of them after the last day. Challenge 2's board share is
/// counted against these days' points (the plan: "এখন পর্যন্ত যত দিন
/// গেছে", 700 at the end).
int challengeDaysSoFar(AmalChallenge challenge, DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  if (day.isAfter(challenge.lastDay)) return challenge.days;
  final index = challenge.indexOf(day);
  return index == null ? 0 : index + 1;
}

/// Pure: a challenge 2 board row's share, [total] points of the
/// [daysSoFar] days' 100 each, rounded down (0 to 100).
int challengeBoardPercent(int total, int daysSoFar) {
  if (daysSoFar <= 0 || total <= 0) return 0;
  final percent = total ~/ daysSoFar;
  return percent > 100 ? 100 : percent;
}

/// Pure: what the day report sends for [part]. A part with a second way
/// (a sister's Quran: read 5 minutes or listen 10) is sent as one count in
/// the part's own unit, the better of the two (listening minutes count
/// half), so the server and the admin pages never see which way it was.
/// Whole minutes, rounded down, like the server.
int challengeCombinedCount(ChallengePart part, Map<String, int> counts) {
  final own = counts[part.key] ?? 0;
  final alt = part.altKey;
  final altTarget = part.altTarget;
  if (alt == null || altTarget == null || altTarget < 1) return own;
  final fromAlt = ((counts[alt] ?? 0) * part.target) ~/ altTarget;
  return fromAlt > own ? fromAlt : own;
}
