import '../../quran/domain/quran_models.dart';
import 'journey_engine.dart';
import 'journey_models.dart';
import 'journey_pace.dart';

/// Daily Quran Journey J2: what happens at an ayah's end once the day's
/// target is near, and the figures the journey page will show (J6).

enum JourneyBoundaryAction {
  /// Keep going.
  carryOn,

  /// Tell the person today's target is reached (once); they choose to
  /// finish or go on. Reading never stops by itself.
  showTargetReached,

  /// Listening: the ayah playing has ended and the target is reached, so
  /// the recitation stops here (never in the middle of an ayah).
  stopHere,
}

/// Called at the end of each ayah (read: the person moved on; listening:
/// the ayah's audio finished).
JourneyBoundaryAction journeyAtAyahEnd({
  required JourneyMode mode,
  required bool targetReached,
  required bool extended,
  required bool alreadyShown,
  bool oneAyah = false,
}) {
  if (oneAyah) {
    return mode == JourneyMode.listen || mode == JourneyMode.listenAlong
        ? JourneyBoundaryAction.stopHere
        : JourneyBoundaryAction.showTargetReached;
  }
  if (!targetReached || extended) return JourneyBoundaryAction.carryOn;
  if (mode == JourneyMode.listen || mode == JourneyMode.listenAlong) {
    return JourneyBoundaryAction.stopHere;
  }
  return alreadyShown
      ? JourneyBoundaryAction.carryOn
      : JourneyBoundaryAction.showTargetReached;
}

/// The journey's figures, all from confirmed ayahs and counted time;
/// every forecast is marked as an estimate.
class JourneyAnalytics {
  const JourneyAnalytics({
    required this.coveredAyahs,
    required this.rangeAyahs,
    required this.completedSurahs,
    required this.completedJuz,
    required this.completedDays,
    required this.averageDailySeconds,
    required this.ayahsPerMinute,
    required this.secondsLeftEstimate,
    required this.finish,
    required this.confidence,
  });

  final int coveredAyahs;
  final int rangeAyahs;

  /// Surahs and juz whose every ayah (inside the journey) is confirmed.
  final List<int> completedSurahs;
  final List<int> completedJuz;
  final int completedDays;

  /// Over the last 7 days with the journey active (paused days left out).
  final int averageDailySeconds;

  /// From confirmed ayahs over counted time (null before any).
  final double? ayahsPerMinute;

  /// Estimate: time left to the range's end at the learned pace.
  final double secondsLeftEstimate;

  /// Estimate: when it ends at the daily target.
  final JourneyFinishEstimate finish;
  final JourneyPaceConfidence confidence;

  double get coveredFraction => rangeAyahs == 0 ? 0 : coveredAyahs / rangeAyahs;
}

JourneyAnalytics journeyAnalytics({
  required QuranData data,
  required JourneyState journey,
  required JourneyPaceModel pace,
  required DateTime now,
}) {
  final range = journey.config.range;
  final first = data.indexOf(range.start);
  final last = data.indexOf(range.end);
  final cov = journey.coverage;

  final surahs = <int>[];
  for (
    var s = data.surahAt(first).number;
    s <= data.surahAt(last).number;
    s++
  ) {
    final info = data.surah(s);
    final a = info.startIndex < first ? first : info.startIndex;
    final b = info.endIndex > last ? last : info.endIndex;
    // Only whole surahs inside the journey count as "completed".
    if (a == info.startIndex &&
        b == info.endIndex &&
        cov.countIn(a, b) == b - a + 1) {
      surahs.add(s);
    }
  }
  final juzList = <int>[];
  final juzCount = data.metadata.juzStarts.length;
  for (var j = data.juzAt(first); j <= data.juzAt(last); j++) {
    final a = data.indexOf(data.juzStart(j));
    final b = j < juzCount
        ? data.indexOf(data.juzStart(j + 1)) - 1
        : data.ayahCount - 1;
    if (a >= first && b <= last && cov.countIn(a, b) == b - a + 1) {
      juzList.add(j);
    }
  }

  var sum = 0;
  var counted = 0;
  for (var i = 0; i < 7; i++) {
    final day = journeyDayKey(DateTime(now.year, now.month, now.day - i));
    if (journeyDayPaused(journey, day)) continue;
    if (day.compareTo(journeyDayKey(journey.config.createdAt)) < 0) break;
    sum += journey.days[day]?.activeSeconds ?? 0;
    counted++;
  }

  final confirmed = journey.days.values.fold(0, (a, d) => a + d.ayahsConfirmed);
  final confirmedSeconds = journey.days.values
      .where((d) => d.ayahsConfirmed > 0)
      .fold(0, (a, d) => a + d.activeSeconds);
  final kind = journeyPaceKindOf(journey.config.mode);
  final left = journey.isCompleted
      ? 0.0
      : journeySecondsToEnd(
          data: data,
          range: range,
          from: journey.position,
          model: pace,
          kind: kind,
          reciterId: journey.config.reciterId,
        );
  final today = journeyDayOf(journey, journeyDayKey(now));
  return JourneyAnalytics(
    coveredAyahs: cov.countIn(first, last),
    rangeAyahs: last - first + 1,
    completedSurahs: surahs,
    completedJuz: juzList,
    completedDays: journeyCompletedDays(journey).length,
    averageDailySeconds: counted == 0 ? 0 : (sum / counted).round(),
    ayahsPerMinute: confirmed == 0 || confirmedSeconds == 0
        ? null
        : confirmed / (confirmedSeconds / 60),
    secondsLeftEstimate: left,
    finish: journeyFinishEstimate(
      secondsLeft: left,
      dailySeconds: journey.config.dailySeconds,
      today: now,
      doneToday: today.activeSeconds,
    ),
    confidence: pace.confidenceOf(kind, reciterId: journey.config.reciterId),
  );
}
