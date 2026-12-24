import '../../quran/domain/quran_models.dart';
import 'journey_engine.dart';
import 'journey_models.dart';

/// How a day of the journey looks on the 30-day strip (J5, প৮).
enum JourneyDayLook {
  /// The day's target was met.
  done,

  /// Some time, not the whole target.
  partial,

  /// A pause covered the day.
  paused,

  /// Nothing (never counted as debt).
  empty,
}

/// Days in a row whose target was met, ending today, or yesterday when
/// today is still open. Paused days neither break nor add to it.
int journeyStreak(JourneyState s, DateTime today) {
  var day = DateTime(today.year, today.month, today.day);
  var count = 0;
  // Today counts once met; while open it doesn't break the streak.
  if (journeyDayOf(s, journeyDayKey(day)).completed) count++;
  day = DateTime(day.year, day.month, day.day - 1);
  final created = s.config.createdAt;
  final first = DateTime(created.year, created.month, created.day);
  while (!day.isBefore(first)) {
    final key = journeyDayKey(day);
    if (journeyDayOf(s, key).completed) {
      count++;
    } else if (!journeyDayPaused(s, key)) {
      break;
    }
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return count;
}

/// The last [days] days, oldest first, for the strip on the journey page.
List<({String dayKey, JourneyDayLook look})> journeyRecentDays(
  JourneyState s,
  DateTime today, {
  int days = 30,
}) {
  final out = <({String dayKey, JourneyDayLook look})>[];
  for (var i = days - 1; i >= 0; i--) {
    final d = DateTime(today.year, today.month, today.day - i);
    final key = journeyDayKey(d);
    final record = s.days[key];
    final JourneyDayLook look;
    if (record != null && record.completed) {
      look = JourneyDayLook.done;
    } else if (record != null && record.activeSeconds > 0) {
      look = JourneyDayLook.partial;
    } else if (journeyDayPaused(s, key)) {
      look = JourneyDayLook.paused;
    } else {
      look = JourneyDayLook.empty;
    }
    out.add((dayKey: key, look: look));
  }
  return out;
}

/// Seconds read, heard or read in the mushaf on every day of the journey.
int journeyTotalSeconds(JourneyState s) =>
    s.days.values.fold(0, (sum, d) => sum + d.activeSeconds);

/// How far through the range (0..1), by confirmed ayahs.
double journeyRangeProgress(QuranData data, JourneyState s) {
  final total = journeyRangeLength(data, s.config.range);
  if (total <= 0) return 0;
  return (journeyCoveredInRange(data, s) / total).clamp(0.0, 1.0);
}
