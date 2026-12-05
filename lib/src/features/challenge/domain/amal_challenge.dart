import '../../../core/database/database_enums.dart';

/// One counted amal of a challenge: a dhikr (by its canonical key,
/// `DhikrL10nHelper.canonicalItemTitleKey`) read [perTime] times in each of
/// [slots].
class ChallengeDhikr {
  const ChallengeDhikr({
    required this.key,
    required this.perTime,
    required this.slots,
  });

  final String key;
  final int perTime;
  final List<RoutineSlot> slots;

  /// What a full day needs.
  int get dayTarget => perTime * slots.length;
}

/// A week-long amal challenge (Niyamah's paper sheet, now in the app;
/// 2026-12-04, the owner). The whole definition lives here: a later week
/// changes this list.
class AmalChallenge {
  const AmalChallenge({
    required this.id,
    required this.start,
    required this.days,
    required this.dhikr,
  });

  /// Also the synced setting key's suffix (`challenge.<id>`).
  final String id;

  /// The first day (a calendar day).
  final DateTime start;
  final int days;
  final List<ChallengeDhikr> dhikr;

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

const _afterEveryPrayer = [
  RoutineSlot.afterFajr,
  RoutineSlot.afterDhuhr,
  RoutineSlot.afterAsr,
  RoutineSlot.afterMaghrib,
  RoutineSlot.afterIsha,
];
const _morningEvening = [RoutineSlot.afterFajr, RoutineSlot.afterMaghrib];

/// Niyamah amal challenge, week 1 (the owner, 2026-12-04): five prayers,
/// Istighfar and Durood 40 after each prayer (200 a day), and the morning
/// and evening amal.
final niyamahWeek1 = AmalChallenge(
  id: 'niyamah_w1',
  start: DateTime(2026, 12, 6),
  days: 7,
  dhikr: const [
    ChallengeDhikr(
      key: 'astaghfirullah',
      perTime: 40,
      slots: _afterEveryPrayer,
    ),
    ChallengeDhikr(
      key: 'durood_shareef',
      perTime: 40,
      slots: _afterEveryPrayer,
    ),
    ChallengeDhikr(key: 'three_quls', perTime: 3, slots: _morningEvening),
    ChallengeDhikr(key: 'allahumma_ajirni', perTime: 7, slots: _morningEvening),
    ChallengeDhikr(key: 'bismillahilladhi', perTime: 3, slots: _morningEvening),
    ChallengeDhikr(key: 'hasbiyallahu', perTime: 7, slots: _morningEvening),
  ],
);

/// The challenge running or about to run (null when none).
AmalChallenge? currentAmalChallenge(DateTime today) =>
    niyamahWeek1.showsOn(today) ? niyamahWeek1 : null;

/// The five fard prayers of a day, as the prayer page stores them.
const challengePrayerNames = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// One prayer row of a day, reduced to what the challenge needs.
class ChallengePrayerMark {
  const ChallengePrayerMark({
    required this.prayerName,
    required this.fardStatus,
    required this.isJumuah,
    required this.jumuahStatus,
  });

  final String prayerName;
  final String fardStatus;
  final bool isJumuah;
  final String? jumuahStatus;

  /// Prayed on time or as kaza (the owner: week 1 is basic), Jumu'ah or
  /// Dhuhr instead. Excused does not count (the owner, 2026-12-05: week 1
  /// stays simple, sisters with excused days sit this week out).
  bool get counts {
    if (isJumuah) {
      return jumuahStatus == JumuahStatus.prayedJumuah.value ||
          jumuahStatus == JumuahStatus.prayedDhuhrInstead.value;
    }
    return fardStatus == FardStatus.prayed.value ||
        fardStatus == FardStatus.kaza.value;
  }
}

/// How one day of the challenge went.
class ChallengeDay {
  const ChallengeDay({
    required this.date,
    required this.prayersDone,
    required this.dhikrCounts,
    required this.challenge,
    this.prayerMarks = const {},
  });

  final DateTime date;

  /// Each fard prayer's mark that day (by prayer name; none = not marked).
  final Map<String, ChallengePrayerMark> prayerMarks;

  /// Of the five fard prayers.
  final int prayersDone;

  /// Day count per dhikr key.
  final Map<String, int> dhikrCounts;
  final AmalChallenge challenge;

  int countOf(String key) => dhikrCounts[key] ?? 0;

  bool dhikrDone(ChallengeDhikr dhikr) => countOf(dhikr.key) >= dhikr.dayTarget;

  bool get prayersComplete => prayersDone >= challengePrayerNames.length;

  bool get complete => prayersComplete && challenge.dhikr.every(dhikrDone);

  /// Parts done, of [totalParts] (each prayer and each dhikr is one part).
  int get partsDone => prayersDone + challenge.dhikr.where(dhikrDone).length;

  int get totalParts => challengePrayerNames.length + challenge.dhikr.length;
}

/// The day of [date] from its prayer marks and dhikr counts.
ChallengeDay challengeDayOf({
  required AmalChallenge challenge,
  required DateTime date,
  required Iterable<ChallengePrayerMark> prayers,
  required Map<String, int> dhikrCounts,
}) {
  final marks = <String, ChallengePrayerMark>{};
  for (final mark in prayers) {
    // A counted mark wins over another row of the same prayer.
    final before = marks[mark.prayerName];
    if (before == null || (!before.counts && mark.counts)) {
      marks[mark.prayerName] = mark;
    }
  }
  return ChallengeDay(
    date: DateTime(date.year, date.month, date.day),
    prayersDone: challengePrayerNames
        .where((name) => marks[name]?.counts ?? false)
        .length,
    dhikrCounts: dhikrCounts,
    challenge: challenge,
    prayerMarks: marks,
  );
}
