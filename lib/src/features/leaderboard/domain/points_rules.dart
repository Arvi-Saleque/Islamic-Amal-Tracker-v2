import 'dart:math' as math;

/// The points leaderboard's rules (update 4113). The server is the judge
/// (supabase/migrations/0087_points_leaderboard.sql keeps the same numbers in
/// `points_config.rules`, so the owner can change one there without a
/// build); the app uses these defaults for the rules sheet and the tests,
/// and [scorePointsDay] runs the same cases as the server's
/// `points_score_day` (test/features/leaderboard/points_parity_cases.json).
///
/// Decided with the owner on 2026-12-19 (as recommended, all changeable):
/// a day has at most 100 points and never a minus; marks count until the
/// next Fajr; a 5-day run inside a week gives +10; badges at 3, 7, 10, 20,
/// 40, 100 and 365 days; Istighfar and Durood together 1000 give +2; sisters
/// rank by per cent of their counted days; only the app's own amal earn
/// public points; a new member starts as "only me".
class PointsRules {
  const PointsRules._();

  /// Per prayer, a brother: in jamaat from the first takbir (the jamaat
  /// split on), in jamaat, masbuq, alone, kaza.
  static const brotherTakbirUla = 13;
  static const brotherJamaat = 11;
  static const brotherMasbuq = 10;
  static const brotherAlone = 8;

  /// Per prayer, a sister: awal waqt, on time (no time given), late.
  static const sisterAwal = 13;
  static const sisterOnTime = 11;
  static const sisterLate = 8;

  static const kaza = 3;

  /// The five fard together.
  static const fardMax = 5 * brotherTakbirUla;

  static const sunnahMax = 10;
  static const amalPerItem = 1;
  static const amalMax = 8;

  /// (count, points): the day's dhikr total reaching `count` gives `points`.
  static const dhikrTiers = <(int, int)>[
    (50, 1),
    (100, 2),
    (200, 3),
    (300, 4),
    (500, 5),
    (750, 6),
    (1000, 7),
  ];
  static int get dhikrMax => dhikrTiers.last.$2;

  static const quranMax = 8;

  /// How much reading of each unit gives one point.
  static const quranPerPoint = <String, double>{
    'minutes': 10,
    'pages': 2,
    'ayah': 10,
    'surah': 1,
    'juz': 0.2,
  };

  /// A "custom" Quran reading whose target was reached.
  static const quranCustomDone = 2;

  /// Istighfar and Durood together reaching [targetCount] give [targetBonus].
  static const targetCount = 1000;
  static const targetBonus = 2;

  /// A run of [weekStreakDays] days inside one week (Saturday to Friday)
  /// gives [weekStreakBonus]: once for all fard and sunnah, once for all
  /// five with takbir-e-ula (a sister: awal waqt).
  static const weekStreakDays = 5;
  static const weekStreakBonus = 10;

  /// Lifetime streak badges (days in a row with every fard prayed).
  static const badgeDays = <int>[3, 7, 10, 20, 40, 100, 365];

  /// A sister ranks as final from this many counted days in the period.
  static const sisterMinDays = 3;

  /// Times a member may move between the brothers' and sisters' boards.
  static const genderChangeLimit = 3;

  /// The day's maximum when every prayer counts.
  static const dayMax =
      fardMax + sunnahMax + amalMax + 7 + quranMax + targetBonus;

  /// The badge for a streak of [days] (0 below the first).
  static int badgeFor(int days) =>
      badgeDays.where((d) => d <= days).fold(0, math.max);

  /// The next badge after [days], or null after the last.
  static int? nextBadgeAfter(int days) {
    for (final d in badgeDays) {
      if (d > days) return d;
    }
    return null;
  }
}

/// One prayer's marks as the server reads them from `prayer_logs`.
class PointsPrayerInput {
  const PointsPrayerInput({
    required this.key,
    this.fard = 'not_marked',
    this.jamaat = '',
    this.punctuality = '',
    this.sunnahBefore = '',
    this.sunnahAfter = '',
    this.witr = '',
    this.jumuah = false,
    this.jumuahStatus = '',
    this.late = false,
  });

  factory PointsPrayerInput.fromJson(Map<String, Object?> json) =>
      PointsPrayerInput(
        key: json['key'] as String,
        fard: (json['fard'] as String?) ?? 'not_marked',
        jamaat: (json['jamaat'] as String?) ?? '',
        punctuality: (json['punct'] as String?) ?? '',
        sunnahBefore: (json['sb'] as String?) ?? '',
        sunnahAfter: (json['sa'] as String?) ?? '',
        witr: (json['witr'] as String?) ?? '',
        jumuah: (json['jumuah'] as bool?) ?? false,
        jumuahStatus: (json['js'] as String?) ?? '',
        late: (json['late'] as bool?) ?? false,
      );

  final String key;
  final String fard;
  final String jamaat;
  final String punctuality;
  final String sunnahBefore;
  final String sunnahAfter;
  final String witr;
  final bool jumuah;
  final String jumuahStatus;

  /// Marked after the next day's cutoff (about the next Fajr).
  final bool late;
}

/// One Quran reading of the day.
class PointsQuranInput {
  const PointsQuranInput({required this.unit, required this.value, this.target});

  factory PointsQuranInput.fromJson(Map<String, Object?> json) =>
      PointsQuranInput(
        unit: (json['unit'] as String?) ?? '',
        value: (json['value'] as num?)?.toDouble() ?? 0,
        target: (json['target'] as num?)?.toDouble(),
      );

  final String unit;
  final double value;
  final double? target;
}

/// A day's summary: what the server's `points_collect_day` builds.
class PointsDayInput {
  const PointsDayInput({
    required this.female,
    this.split = false,
    this.prayers = const [],
    this.amal = 0,
    this.dhikr = 0,
    this.target = 0,
    this.quran = const [],
  });

  factory PointsDayInput.fromJson(Map<String, Object?> json) => PointsDayInput(
    female: json['gender'] == 'female',
    split: (json['split'] as bool?) ?? false,
    prayers: [
      for (final p in (json['prayers'] as List? ?? const []))
        PointsPrayerInput.fromJson((p as Map).cast<String, Object?>()),
    ],
    amal: (json['amal'] as num?)?.toInt() ?? 0,
    dhikr: (json['dhikr'] as num?)?.toInt() ?? 0,
    target: (json['target'] as num?)?.toInt() ?? 0,
    quran: [
      for (final q in (json['quran'] as List? ?? const []))
        PointsQuranInput.fromJson((q as Map).cast<String, Object?>()),
    ],
  );

  final bool female;

  /// The jamaat split (takbir-e-ula / masbuq) is on: only then can a
  /// brother's jamaat be from the first takbir.
  final bool split;
  final List<PointsPrayerInput> prayers;

  /// The app's own amal done that day (distinct items).
  final int amal;
  final int dhikr;

  /// Istighfar and Durood together.
  final int target;
  final List<PointsQuranInput> quran;
}

/// A day's points, part by part.
class PointsDayScore {
  const PointsDayScore({
    required this.points,
    required this.max,
    required this.eligible,
    required this.allFard,
    required this.allSunnah,
    required this.perfect,
    required this.fajrTakbir,
    required this.fard,
    required this.sunnah,
    required this.amal,
    required this.dhikr,
    required this.quran,
    required this.target,
  });

  final int points;
  final int max;

  /// False for a day with every prayer excused: not counted at all.
  final bool eligible;
  final bool allFard;
  final bool allSunnah;

  /// Every counted prayer from the first takbir (a sister: awal waqt).
  final bool perfect;
  final bool fajrTakbir;
  final int fard;
  final int sunnah;
  final int amal;
  final int dhikr;
  final int quran;
  final int target;
}

const _prayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// The sunnah parts that belong to each prayer (witr with Isha).
const _sunnahParts = <String, List<String>>{
  'fajr': ['sb'],
  'dhuhr': ['sb', 'sa'],
  'asr': [],
  'maghrib': ['sa'],
  'isha': ['sa', 'witr'],
};

/// The server's `points_score_day` in Dart.
PointsDayScore scorePointsDay(PointsDayInput input) {
  final male = !input.female;
  var countable = 0;
  var fardPoints = 0;
  var prayed = 0;
  var top = 0;
  var fajrTop = false;
  var partsTotal = 0;
  var partsDone = 0;

  for (final key in _prayerKeys) {
    final p =
        input.prayers.where((x) => x.key == key).firstOrNull ??
        PointsPrayerInput(key: key);
    var fard = p.fard.isEmpty ? 'not_marked' : p.fard;
    final jumuah = p.jumuah && key == 'dhuhr';
    var js = p.jumuahStatus.isEmpty ? 'not_marked' : p.jumuahStatus;
    if (fard == 'excused' || (jumuah && js == 'excused')) continue;
    countable++;
    if (p.late) {
      fard = 'not_marked';
      js = 'not_marked';
    }

    var pts = 0;
    var isTop = false;
    var isPrayed = false;
    if (jumuah && js == 'prayed_jumuah') {
      isPrayed = true;
      if (male) {
        isTop = input.split;
        pts = input.split
            ? PointsRules.brotherTakbirUla
            : PointsRules.brotherJamaat;
      } else {
        isTop = true;
        pts = PointsRules.sisterAwal;
      }
    } else if (fard == 'prayed' ||
        (jumuah && js == 'prayed_dhuhr_instead')) {
      isPrayed = true;
      if (male) {
        if (fard == 'prayed' && p.jamaat == 'congregation') {
          if (input.split && p.punctuality != 'late_within_time') {
            isTop = true;
            pts = PointsRules.brotherTakbirUla;
          } else {
            pts = PointsRules.brotherJamaat;
          }
        } else if (fard == 'prayed' && p.jamaat == 'congregation_masbuq') {
          pts = PointsRules.brotherMasbuq;
        } else {
          pts = PointsRules.brotherAlone;
        }
      } else if (p.punctuality == 'on_time') {
        isTop = true;
        pts = PointsRules.sisterAwal;
      } else if (p.punctuality == 'late_within_time') {
        pts = PointsRules.sisterLate;
      } else {
        pts = PointsRules.sisterOnTime;
      }
    } else if (fard == 'kaza') {
      pts = PointsRules.kaza;
    }

    fardPoints += pts;
    if (isPrayed) prayed++;
    if (isTop) top++;
    if (key == 'fajr' && isTop && male) fajrTop = true;

    for (final part in _sunnahParts[key]!) {
      final status = switch (part) {
        'sb' => p.sunnahBefore,
        'sa' => p.sunnahAfter,
        _ => p.witr,
      };
      if (status == 'not_applicable') continue;
      partsTotal++;
      if (!p.late && status == 'prayed') partsDone++;
    }
  }

  if (countable == 0) {
    return const PointsDayScore(
      points: 0,
      max: 0,
      eligible: false,
      allFard: false,
      allSunnah: false,
      perfect: false,
      fajrTakbir: false,
      fard: 0,
      sunnah: 0,
      amal: 0,
      dhikr: 0,
      quran: 0,
      target: 0,
    );
  }

  final sunnahMax = partsTotal > 0 ? PointsRules.sunnahMax : 0;
  final sunnah = partsTotal > 0
      ? (PointsRules.sunnahMax * partsDone / partsTotal).round()
      : 0;
  final amal = math.min(
    math.max(input.amal, 0) * PointsRules.amalPerItem,
    PointsRules.amalMax,
  );
  var dhikr = 0;
  for (final (count, points) in PointsRules.dhikrTiers) {
    if (input.dhikr >= count) dhikr = math.max(dhikr, points);
  }
  var quranRaw = 0.0;
  for (final q in input.quran) {
    final per = PointsRules.quranPerPoint[q.unit];
    if (per != null && per > 0) {
      quranRaw += math.max(q.value, 0) / per;
    } else if (q.unit == 'custom' &&
        (q.target ?? 0) > 0 &&
        q.value >= q.target!) {
      quranRaw += PointsRules.quranCustomDone;
    }
  }
  // Same as the server's floor(numeric): a tiny epsilon keeps 2.0 from
  // reading as 1.9999.
  final quran = math.min((quranRaw + 1e-9).floor(), PointsRules.quranMax);
  final target = input.target >= PointsRules.targetCount
      ? PointsRules.targetBonus
      : 0;

  return PointsDayScore(
    points: fardPoints + sunnah + amal + dhikr + quran + target,
    max:
        countable * PointsRules.brotherTakbirUla +
        sunnahMax +
        PointsRules.amalMax +
        PointsRules.dhikrMax +
        PointsRules.quranMax +
        PointsRules.targetBonus,
    eligible: true,
    allFard: prayed == countable,
    allSunnah: partsTotal > 0 && partsDone == partsTotal,
    perfect: top == countable,
    fajrTakbir: fajrTop,
    fard: fardPoints,
    sunnah: sunnah,
    amal: amal,
    dhikr: dhikr,
    quran: quran,
    target: target,
  );
}
