import 'dart:math' as math;

import '../../stats/data/stats_models.dart';
import '../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../tracker/presentation/reading/utils/reading_l10n_helper.dart';
import '../data/leaderboard_repository.dart';
import 'leaderboard_period.dart';
import 'points_rules.dart';

/// The six parts of a day's points, in the order the server stores them
/// (`points_days.parts`).
enum PointsCategory {
  fard('fard'),
  sunnah('sunnah'),
  amal('amal'),
  dhikr('dhikr'),
  quran('quran'),
  target('target');

  const PointsCategory(this.part);

  /// The key in [LeaderboardDay.parts].
  final String part;
}

/// The points [day] got in [category] (the server's own number).
int pointsIn(LeaderboardDay day, PointsCategory category) =>
    day.parts[category.part] ?? 0;

/// The most [category] could give on [day]: the server's maximum split the
/// way `points_score_day` builds it (five counted prayers × 13, sunnah 10
/// when the day had any sunnah to pray, amal 8, dhikr 7, Quran 8, target 2).
int pointsMaxIn(LeaderboardDay day, PointsCategory category) {
  if (!day.eligible) return 0;
  const others =
      PointsRules.amalMax +
      7 + // the top dhikr tier
      PointsRules.quranMax +
      PointsRules.targetBonus;
  final prayers = day.counts['prayers'];
  final sunnahTotal = day.counts['sunnah_total'];
  final int fardMax;
  final int sunnahMax;
  if (prayers != null) {
    fardMax = prayers * PointsRules.brotherTakbirUla;
    sunnahMax = (sunnahTotal ?? 0) > 0 ? PointsRules.sunnahMax : 0;
  } else {
    // An old row without counts: max = prayers × 13 + (0 or 10) + others,
    // and 10 is never a multiple of 13 at these sizes.
    final rest = math.max(day.maxPoints - others, 0);
    sunnahMax = rest % PointsRules.brotherTakbirUla == 0
        ? 0
        : PointsRules.sunnahMax;
    fardMax = rest - sunnahMax;
  }
  return switch (category) {
    PointsCategory.fard => fardMax,
    PointsCategory.sunnah => sunnahMax,
    PointsCategory.amal => PointsRules.amalMax,
    PointsCategory.dhikr => PointsRules.dhikrMax,
    PointsCategory.quran => PointsRules.quranMax,
    PointsCategory.target => PointsRules.targetBonus,
  };
}

// ---------------------------------------------------------------------------
// One prayer's mark, the way the server scores it
// ---------------------------------------------------------------------------

/// What a prayer's marks count as on the board.
enum PointsPrayerMark {
  takbirUla,
  jamaat,
  masbuq,
  alone,
  awal,
  onTime,
  lateWaqt,
  jumuah,
  dhuhrInstead,
  kaza,
  missed,
  notMarked,

  /// Marked after the next morning's cutoff: counted as not marked.
  markedLate,

  /// Excused: left out of the day (no points, no maximum).
  excused,
}

/// One fard prayer's line: its mark and the points it got (null when it is
/// left out of the day).
class PointsPrayerLine {
  const PointsPrayerLine({
    required this.key,
    required this.mark,
    required this.points,
    required this.jumuah,
    required this.sunnahDone,
    required this.sunnahTotal,
    required this.witr,
  });

  /// fajr, dhuhr, asr, maghrib, isha.
  final String key;
  final PointsPrayerMark mark;
  final int? points;

  /// Friday's Dhuhr tracked as Jumu'ah.
  final bool jumuah;

  /// The prayer's sunnah parts (witr not included) prayed and counted.
  final int sunnahDone;
  final int sunnahTotal;

  /// Isha's witr: true prayed, false not, null not part of the day.
  final bool? witr;
}

const pointsPrayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

const _sunnahParts = <String, List<String>>{
  'fajr': ['sb'],
  'dhuhr': ['sb', 'sa'],
  'asr': [],
  'maghrib': ['sa'],
  'isha': ['sa'],
};

/// [p]'s mark and points, case for case the same as [scorePointsDay] (the
/// tests check that the lines add up to its fard points).
PointsPrayerLine pointsPrayerLine(
  PointsPrayerInput p, {
  required bool female,
  required bool split,
}) {
  final male = !female;
  final jumuah = p.jumuah && p.key == 'dhuhr';
  var fard = p.fard.isEmpty ? 'not_marked' : p.fard;
  var js = p.jumuahStatus.isEmpty ? 'not_marked' : p.jumuahStatus;

  int countParts(List<String> parts) =>
      parts.where((part) => _status(p, part) != 'not_applicable').length;
  int doneParts(List<String> parts) =>
      p.late ? 0 : parts.where((part) => _status(p, part) == 'prayed').length;

  final parts = _sunnahParts[p.key] ?? const <String>[];
  final excused = fard == 'excused' || (jumuah && js == 'excused');
  final witrApplies = p.key == 'isha' && !excused && p.witr != 'not_applicable';
  final witr = witrApplies ? (!p.late && p.witr == 'prayed') : null;
  if (excused) {
    return PointsPrayerLine(
      key: p.key,
      mark: PointsPrayerMark.excused,
      points: null,
      jumuah: jumuah,
      sunnahDone: 0,
      sunnahTotal: 0,
      witr: null,
    );
  }

  final (PointsPrayerMark mark, int points) result;
  final marked = fard != 'not_marked' || (jumuah && js != 'not_marked');
  if (p.late) {
    fard = 'not_marked';
    js = 'not_marked';
  }
  if (p.late && marked) {
    result = (PointsPrayerMark.markedLate, 0);
  } else if (jumuah && js == 'prayed_jumuah') {
    result = male
        ? (
            PointsPrayerMark.jumuah,
            split ? PointsRules.brotherTakbirUla : PointsRules.brotherJamaat,
          )
        : (PointsPrayerMark.jumuah, PointsRules.sisterAwal);
  } else if (fard == 'prayed' || (jumuah && js == 'prayed_dhuhr_instead')) {
    if (male) {
      if (fard == 'prayed' && p.jamaat == 'congregation') {
        result = split && p.punctuality != 'late_within_time'
            ? (PointsPrayerMark.takbirUla, PointsRules.brotherTakbirUla)
            : (PointsPrayerMark.jamaat, PointsRules.brotherJamaat);
      } else if (fard == 'prayed' && p.jamaat == 'congregation_masbuq') {
        result = (PointsPrayerMark.masbuq, PointsRules.brotherMasbuq);
      } else if (fard != 'prayed') {
        result = (PointsPrayerMark.dhuhrInstead, PointsRules.brotherAlone);
      } else {
        result = (PointsPrayerMark.alone, PointsRules.brotherAlone);
      }
    } else if (p.punctuality == 'on_time') {
      result = (PointsPrayerMark.awal, PointsRules.sisterAwal);
    } else if (p.punctuality == 'late_within_time') {
      result = (PointsPrayerMark.lateWaqt, PointsRules.sisterLate);
    } else if (fard != 'prayed') {
      result = (PointsPrayerMark.dhuhrInstead, PointsRules.sisterOnTime);
    } else {
      result = (PointsPrayerMark.onTime, PointsRules.sisterOnTime);
    }
  } else if (fard == 'kaza') {
    result = (PointsPrayerMark.kaza, PointsRules.kaza);
  } else if (fard == 'missed') {
    result = (PointsPrayerMark.missed, 0);
  } else {
    result = (PointsPrayerMark.notMarked, 0);
  }

  return PointsPrayerLine(
    key: p.key,
    mark: result.$1,
    points: result.$2,
    jumuah: jumuah,
    sunnahDone: doneParts(parts),
    sunnahTotal: countParts(parts),
    witr: witr,
  );
}

String _status(PointsPrayerInput p, String part) => switch (part) {
  'sb' => p.sunnahBefore,
  'sa' => p.sunnahAfter,
  _ => p.witr,
};

// ---------------------------------------------------------------------------
// A day on this phone, scored with the server's rules
// ---------------------------------------------------------------------------

/// One amal of the day and whether it can earn board points (the app's own
/// amal only, rule 6).
class PointsAmalLine {
  const PointsAmalLine({
    required this.title,
    required this.done,
    required this.counts,
  });

  final String title;
  final bool done;
  final bool counts;
}

/// One Quran reading that counts.
class PointsQuranLine {
  const PointsQuranLine({
    required this.title,
    required this.unit,
    required this.value,
  });

  final String title;
  final String unit;
  final double value;
}

/// The day as this phone has it, run through the same rules as the server
/// ([scorePointsDay]); the page shows its lines only where it agrees with
/// the server's numbers.
class PointsLocalDay {
  const PointsLocalDay({
    required this.score,
    required this.prayers,
    required this.amal,
    required this.dhikrTotal,
    required this.istighfar,
    required this.durood,
    required this.quran,
  });

  final PointsDayScore score;
  final List<PointsPrayerLine> prayers;
  final List<PointsAmalLine> amal;
  final int dhikrTotal;
  final int istighfar;
  final int durood;
  final List<PointsQuranLine> quran;

  int pointsIn(PointsCategory category) => switch (category) {
    PointsCategory.fard => score.fard,
    PointsCategory.sunnah => score.sunnah,
    PointsCategory.amal => score.amal,
    PointsCategory.dhikr => score.dhikr,
    PointsCategory.quran => score.quran,
    PointsCategory.target => score.target,
  };

  /// The amal that earn points and were done (distinct, as the server).
  int get countedAmal => amal.where((a) => a.done && a.counts).length;

  int get sunnahDone =>
      prayers.fold(0, (n, p) => n + p.sunnahDone + (p.witr == true ? 1 : 0));
  int get sunnahTotal =>
      prayers.fold(0, (n, p) => n + p.sunnahTotal + (p.witr == null ? 0 : 1));
}

/// The instant a mark of [day] must be made by to count: 05:00 the next
/// morning, Asia/Dhaka (UTC+6 all year), as `mark_cutoff`.
DateTime pointsMarkCutoff(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day, 23);

const _quranKeys = {'quran', 'quran_10_minutes'};
const _targetIstighfar = 'astaghfirullah';
const _targetDurood = 'durood_shareef';

/// The phone's [report] scored like the server's `points_collect_day` and
/// `points_score_day`.
PointsLocalDay buildPointsLocalDay(
  DayDetailReport report, {
  required bool female,
  required bool split,
}) {
  final cutoff = pointsMarkCutoff(report.date);
  bool late(DateTime? loggedAt, DateTime? completedAt) {
    final at = loggedAt ?? completedAt;
    return at != null && at.toUtc().isAfter(cutoff);
  }

  final prayers = <PointsPrayerInput>[
    for (final record in report.prayers)
      if (pointsPrayerKeys.contains(record.prayerName))
        PointsPrayerInput(
          key: record.prayerName,
          fard: record.fardStatus,
          jamaat: record.jamaatStatus,
          punctuality: record.punctualityStatus,
          sunnahBefore: record.sunnahBeforeStatus ?? '',
          sunnahAfter: record.sunnahAfterStatus ?? '',
          witr: record.witrStatus ?? '',
          jumuah: record.isJumuah,
          jumuahStatus: record.jumuahStatus ?? '',
          late: late(record.loggedAt, record.completedAt),
        ),
  ];

  final amal = <PointsAmalLine>[];
  final amalKeys = <String>{};
  for (final record in report.amals) {
    final title = record.title.trim();
    final key = DailyAmalL10nHelper.canonicalItemTitleKey(title);
    final counts = key != title.toLowerCase() && key != 'custom';
    final done =
        record.isCompleted && !late(record.loggedAt, record.completedAt);
    amal.add(PointsAmalLine(title: title, done: done, counts: counts));
    if (done && counts) amalKeys.add(key);
  }

  var dhikrTotal = 0;
  var istighfar = 0;
  var durood = 0;
  for (final record in report.dhikrs) {
    final count = math.max(record.completedCount, 0);
    dhikrTotal += count;
    final key = DhikrL10nHelper.canonicalItemTitleKey(record.title);
    if (key == _targetIstighfar) istighfar += count;
    if (key == _targetDurood) durood += count;
  }

  final quran = <PointsQuranLine>[];
  for (final record in report.readings) {
    if (record.completedValue <= 0) continue;
    if (late(record.loggedAt, record.completedAt)) continue;
    final itemKey = ReadingL10nHelper.canonicalItemTitleKey(record.title);
    final categoryKey = ReadingL10nHelper.canonicalCategoryKey(
      record.categoryName ?? '',
    );
    if (!_quranKeys.contains(itemKey) && categoryKey != 'quran') continue;
    quran.add(
      PointsQuranLine(
        title: record.title,
        unit: record.unit ?? '',
        value: record.completedValue,
      ),
    );
  }

  final input = PointsDayInput(
    female: female,
    split: split,
    prayers: prayers,
    amal: amalKeys.length,
    dhikr: dhikrTotal,
    target: istighfar + durood,
    quran: [
      for (final q in quran) PointsQuranInput(unit: q.unit, value: q.value),
    ],
  );
  return PointsLocalDay(
    score: scorePointsDay(input),
    prayers: [
      for (final key in pointsPrayerKeys)
        pointsPrayerLine(
          prayers.where((p) => p.key == key).firstOrNull ??
              PointsPrayerInput(key: key),
          female: female,
          split: split,
        ),
    ],
    amal: amal,
    dhikrTotal: dhikrTotal,
    istighfar: istighfar,
    durood: durood,
    quran: quran,
  );
}

/// The dhikr tier the day is on and the next one ([PointsRules.dhikrTiers]).
({int points, int? nextCount, int? nextPoints}) pointsDhikrTier(int count) {
  var points = 0;
  int? nextCount;
  int? nextPoints;
  for (final (c, p) in PointsRules.dhikrTiers) {
    if (count >= c) {
      points = math.max(points, p);
    } else {
      nextCount = c;
      nextPoints = p;
      break;
    }
  }
  return (points: points, nextCount: nextCount, nextPoints: nextPoints);
}

// ---------------------------------------------------------------------------
// Periods: totals and the week's run bonus
// ---------------------------------------------------------------------------

/// One week's run bonus, as the boards count it (0087): runs of counted
/// days in a row inside the week (an excused day neither counts nor breaks
/// a run); a run of [PointsRules.weekStreakDays] gives
/// [PointsRules.weekStreakBonus], once for all fard and sunnah, once for
/// every fard at the top level.
class PointsWeekBonus {
  const PointsWeekBonus({
    required this.weekStart,
    required this.fullRun,
    required this.perfectRun,
  });

  final DateTime weekStart;

  /// The longest run of days with every fard and sunnah.
  final int fullRun;

  /// The longest run of days with every fard at the top level.
  final int perfectRun;

  bool get fullEarned => fullRun >= PointsRules.weekStreakDays;
  bool get perfectEarned => perfectRun >= PointsRules.weekStreakDays;

  int get earned =>
      (fullEarned ? PointsRules.weekStreakBonus : 0) +
      (perfectEarned ? PointsRules.weekStreakBonus : 0);

  static const available = 2 * PointsRules.weekStreakBonus;
}

/// The run bonus of every week that [days] touch (only [days] count, as the
/// boards count only the period's days).
List<PointsWeekBonus> pointsWeekBonuses(List<LeaderboardDay> days) {
  final byWeek = <DateTime, List<LeaderboardDay>>{};
  for (final day in days) {
    if (!day.eligible) continue;
    byWeek.putIfAbsent(leaderboardWeekStart(day.day), () => []).add(day);
  }
  int longest(List<LeaderboardDay> week, bool Function(LeaderboardDay) ok) {
    var best = 0;
    var run = 0;
    for (final day in week) {
      run = ok(day) ? run + 1 : 0;
      best = math.max(best, run);
    }
    return best;
  }

  final weeks = byWeek.keys.toList()..sort();
  return [
    for (final start in weeks)
      () {
        final week = byWeek[start]!..sort((a, b) => a.day.compareTo(b.day));
        return PointsWeekBonus(
          weekStart: start,
          fullRun: longest(week, (d) => d.allFard && d.allSunnah),
          perfectRun: longest(week, (d) => d.perfect),
        );
      }(),
  ];
}

/// A period's totals from the server's days.
class PointsPeriodTotals {
  const PointsPeriodTotals({
    required this.days,
    required this.points,
    required this.maxPoints,
    required this.bonus,
    required this.countedDays,
    required this.bestDay,
    required this.bestWeek,
    required this.categoryPoints,
    required this.categoryMax,
    required this.weeks,
  });

  factory PointsPeriodTotals.of(List<LeaderboardDay> days) {
    final counted = days.where((d) => d.eligible).toList();
    final weeks = pointsWeekBonuses(days);
    LeaderboardDay? best;
    for (final day in counted) {
      if (best == null || day.points > best.points) best = day;
    }
    final weekTotals = <DateTime, int>{};
    for (final day in counted) {
      final start = leaderboardWeekStart(day.day);
      weekTotals[start] = (weekTotals[start] ?? 0) + day.points;
    }
    for (final week in weeks) {
      weekTotals[week.weekStart] =
          (weekTotals[week.weekStart] ?? 0) + week.earned;
    }
    return PointsPeriodTotals(
      days: days,
      points: counted.fold(0, (n, d) => n + d.points),
      maxPoints: counted.fold(0, (n, d) => n + d.maxPoints),
      bonus: weeks.fold(0, (n, w) => n + w.earned),
      countedDays: counted.length,
      bestDay: best,
      bestWeek: weekTotals.values.fold<int?>(
        null,
        (top, v) => top == null || v > top ? v : top,
      ),
      categoryPoints: {
        for (final c in PointsCategory.values)
          c: counted.fold(0, (n, d) => n + pointsIn(d, c)),
      },
      categoryMax: {
        for (final c in PointsCategory.values)
          c: counted.fold(0, (n, d) => n + pointsMaxIn(d, c)),
      },
      weeks: weeks,
    );
  }

  final List<LeaderboardDay> days;

  /// The days' own points (no bonus).
  final int points;
  final int maxPoints;

  /// The weeks' run bonus.
  final int bonus;
  final int countedDays;
  final LeaderboardDay? bestDay;

  /// The best week's points with its bonus.
  final int? bestWeek;
  final Map<PointsCategory, int> categoryPoints;
  final Map<PointsCategory, int> categoryMax;
  final List<PointsWeekBonus> weeks;

  /// What the brothers' board counts: the days' points and the bonus.
  int get total => points + bonus;

  /// Average points of a counted day.
  double get average => countedDays == 0 ? 0 : points / countedDays;
}

/// This week against the same days of last week: [today] is the n-th day
/// of its week, so only the first n days of last week count (a part week
/// against a whole week says nothing).
({int thisWeek, int lastWeek, int days}) pointsWeekComparison(
  List<LeaderboardDay> days,
  DateTime weekStart,
  DateTime today,
) {
  final start = DateTime(weekStart.year, weekStart.month, weekStart.day);
  final end = DateTime(today.year, today.month, today.day);
  final elapsed = math.min(end.difference(start).inDays + 1, 7);
  final lastStart = start.subtract(const Duration(days: 7));
  var thisWeek = 0;
  var lastWeek = 0;
  for (final day in days) {
    if (!day.eligible) continue;
    final d = DateTime(day.day.year, day.day.month, day.day.day);
    final fromThis = d.difference(start).inDays;
    final fromLast = d.difference(lastStart).inDays;
    if (fromThis >= 0 && fromThis < elapsed) thisWeek += day.points;
    if (fromLast >= 0 && fromLast < elapsed) lastWeek += day.points;
  }
  return (thisWeek: thisWeek, lastWeek: lastWeek, days: elapsed);
}
