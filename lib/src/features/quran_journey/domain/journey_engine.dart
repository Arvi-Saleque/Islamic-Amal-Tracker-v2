import '../../quran/domain/quran_models.dart';
import 'journey_models.dart';

/// Daily Quran Journey J1: the rules, with no storage and no clock of
/// their own (every time comes in as an argument), so tests can walk
/// through days, midnights and time zones.

/// yyyy-MM-dd of [local] on the phone's clock.
String journeyDayKey(DateTime local) {
  final t = local.toLocal();
  return '${t.year.toString().padLeft(4, '0')}-'
      '${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';
}

DateTime journeyDayStart(String dayKey) {
  final p = dayKey.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

/// The range a scope covers.
QuranRange journeyRangeFor(
  QuranData data,
  JourneyScope scope, {
  int? number,
  QuranRange? custom,
}) {
  switch (scope) {
    case JourneyScope.wholeQuran:
      return QuranRange(const QuranRef(1, 1), data.refAt(data.ayahCount - 1));
    case JourneyScope.surah:
      final s = data.surah((number ?? 1).clamp(1, data.surahs.length));
      return QuranRange(QuranRef(s.number, 1), QuranRef(s.number, s.ayahCount));
    case JourneyScope.juz:
      final juz = (number ?? 1).clamp(1, data.metadata.juzStarts.length);
      final start = data.juzStart(juz);
      final end = juz < data.metadata.juzStarts.length
          ? data.refAt(data.indexOf(data.juzStart(juz + 1)) - 1)
          : data.refAt(data.ayahCount - 1);
      return QuranRange(start, end);
    case JourneyScope.custom:
      final r = custom;
      if (r == null) {
        return QuranRange(const QuranRef(1, 1), data.refAt(data.ayahCount - 1));
      }
      return data.validRange(data.clamp(r.start), data.clamp(r.end)) ??
          QuranRange(data.clamp(r.start), data.clamp(r.start));
  }
}

/// A new journey starting at its range's first ayah (or [startAt] inside
/// it, e.g. where the reader is now).
JourneyState newJourney({
  required QuranData data,
  required String id,
  required String accountId,
  required JourneyScope scope,
  int? number,
  QuranRange? custom,
  int minutes = journeyDefaultMinutes,
  JourneyMode mode = JourneyMode.listenAlong,
  QuranRef? startAt,
  required DateTime now,
}) {
  final range = journeyRangeFor(data, scope, number: number, custom: custom);
  var pos = range.start;
  if (startAt != null && inJourneyRange(data, range, startAt)) pos = startAt;
  return JourneyState(
    config: JourneyConfig(
      id: id,
      accountId: accountId,
      scope: scope,
      scopeNumber: scope == JourneyScope.surah || scope == JourneyScope.juz
          ? number
          : null,
      range: range,
      dailySeconds: journeyClampMinutes(minutes) * 60,
      mode: mode,
      createdAt: now,
      updatedAt: now,
    ),
    position: pos,
    coverage: QuranCoverage(data.ayahCount),
  );
}

bool inJourneyRange(QuranData data, QuranRange range, QuranRef ref) =>
    data.isValid(ref) &&
    ref.compareTo(range.start) >= 0 &&
    ref.compareTo(range.end) <= 0;

/// What a step from one ayah to another passes over, so a screen can say
/// "new surah", "juz 3 begins" or "this is the last ayah".
class JourneyStep {
  const JourneyStep({
    required this.ref,
    required this.moved,
    this.newSurah = false,
    this.newJuz = false,
    this.atSurahEnd = false,
    this.atRangeEnd = false,
    this.atQuranEnd = false,
    this.atRangeStart = false,
  });

  final QuranRef ref;

  /// False when the step was refused at a boundary.
  final bool moved;
  final bool newSurah;
  final bool newJuz;

  /// [ref] is the last ayah of its surah / the journey / the Quran.
  final bool atSurahEnd;
  final bool atRangeEnd;
  final bool atQuranEnd;
  final bool atRangeStart;
}

/// One ayah forward ([by] = 1) or back (-1) inside the journey's range;
/// never past its ends, never wrapping round.
JourneyStep journeyStep(
  QuranData data,
  QuranRange range,
  QuranRef from,
  int by,
) {
  final first = data.indexOf(range.start);
  final last = data.indexOf(range.end);
  final at = data.indexOf(from).clamp(first, last);
  final to = (at + by).clamp(first, last);
  return describeJourneyRef(
    data,
    range,
    data.refAt(to),
    previous: at,
    moved: to != at,
  );
}

JourneyStep describeJourneyRef(
  QuranData data,
  QuranRange range,
  QuranRef ref, {
  int? previous,
  bool moved = true,
}) {
  final i = data.indexOf(ref);
  final s = data.surahAt(i);
  return JourneyStep(
    ref: ref,
    moved: moved,
    newSurah:
        previous != null && moved && data.surahAt(previous).number != s.number,
    newJuz: previous != null && moved && data.juzAt(previous) != data.juzAt(i),
    atSurahEnd: i == s.endIndex,
    atRangeEnd: ref == range.end,
    atQuranEnd: i == data.ayahCount - 1,
    atRangeStart: ref == range.start,
  );
}

/// Today's line for the journey's days (created on first use with the
/// target as it is now).
JourneyDay journeyDayOf(JourneyState s, String dayKey) =>
    s.days[dayKey] ??
    JourneyDay(dayKey: dayKey, goalSeconds: s.config.dailySeconds);

/// What a finished (or recovered) session adds to the journey. Idempotent:
/// a session already counted changes nothing. Time goes to each day it
/// was counted on; the position moves only to what was confirmed.
class JourneyCommit {
  const JourneyCommit({
    required this.sessionId,
    required this.mode,
    required this.source,
    required this.outcome,
    required this.startedAt,
    required this.endedAt,
    required this.daySeconds,
    this.confirmFrom,
    this.confirmTo,
    this.credited = true,
    this.countsAsSession = true,
  });

  final String sessionId;
  final JourneyMode? mode;
  final JourneySessionSource source;
  final JourneySessionOutcome outcome;
  final DateTime startedAt;
  final DateTime endedAt;
  final Map<String, int> daySeconds;
  final QuranRef? confirmFrom;
  final QuranRef? confirmTo;
  final bool credited;
  final bool countsAsSession;
}

class JourneyCommitResult {
  const JourneyCommitResult(
    this.state, {
    this.alreadyCounted = false,
    this.newlyConfirmed = 0,
    this.completedNow = false,
  });

  final JourneyState state;
  final bool alreadyCounted;
  final int newlyConfirmed;

  /// The last ayah of the journey was confirmed by this commit.
  final bool completedNow;
}

JourneyCommitResult commitJourneySession(
  QuranData data,
  JourneyState s,
  JourneyCommit c,
) {
  if (s.committedIds.contains(c.sessionId)) {
    return JourneyCommitResult(s, alreadyCounted: true);
  }
  final days = Map<String, JourneyDay>.of(s.days);
  var confirmedCount = 0;
  var coverage = s.coverage;
  var position = s.position;
  var lastConfirmed = s.lastConfirmed;
  var config = s.config;
  DateTime? completedAt = s.completedAt;
  var completedNow = false;

  // Confirmed ayahs, clipped to the journey's range.
  final from = c.confirmFrom;
  final to = c.confirmTo;
  if (c.credited && from != null && to != null && to.compareTo(from) >= 0) {
    final first = data
        .indexOf(from)
        .clamp(
          data.indexOf(config.range.start),
          data.indexOf(config.range.end),
        );
    final last = data
        .indexOf(to)
        .clamp(
          data.indexOf(config.range.start),
          data.indexOf(config.range.end),
        );
    if (last >= first) {
      coverage = coverage.copy();
      confirmedCount = coverage.add(first, last);
      final lastRef = data.refAt(last);
      // The position only moves forward, and only when the confirmed part
      // reaches it: confirming something earlier (going back over a part)
      // never pulls it back.
      final posIndex = data.indexOf(position);
      if (last >= posIndex && first <= posIndex) {
        if (lastRef == config.range.end) {
          position = lastRef;
          config = config.copyWith(
            status: JourneyStatus.completed,
            updatedAt: c.endedAt,
          );
          completedAt = c.endedAt;
          completedNow = true;
        } else {
          position = data.refAt(last + 1);
        }
      }
      if (lastConfirmed == null || lastRef.compareTo(lastConfirmed) > 0) {
        lastConfirmed = lastRef;
      }
    }
  }

  // Time, per day.
  if (c.credited) {
    var firstDay = true;
    final keys = c.daySeconds.keys.toList()..sort();
    for (final key in keys) {
      final sec = c.daySeconds[key]!;
      if (sec <= 0) continue;
      final day = journeyDayOf(s, key);
      days[key] = day.add(
        read:
            c.mode == JourneyMode.read || c.mode == JourneyMode.readTranslation
            ? sec
            : 0,
        listen: c.mode == JourneyMode.listen ? sec : 0,
        along: c.mode == JourneyMode.listenAlong ? sec : 0,
        mushaf: c.mode == null ? sec : 0,
        sessions: firstDay && c.countsAsSession ? 1 : 0,
      );
      firstDay = false;
    }
    if (confirmedCount > 0) {
      final key = journeyDayKey(c.endedAt);
      days[key] = journeyDayOf(
        s.copyWith(days: days),
        key,
      ).add(ayahs: confirmedCount);
    }
  }

  final record = JourneySessionRecord(
    id: c.sessionId,
    startedAt: c.startedAt,
    endedAt: c.endedAt,
    mode: c.mode ?? JourneyMode.read,
    source: c.source,
    outcome: c.outcome,
    seconds: c.daySeconds.values.fold(0, (a, b) => a + b),
    from: c.credited && confirmedCount > 0 ? from : null,
    to: c.credited && confirmedCount > 0 ? to : null,
    credited: c.credited,
  );
  return JourneyCommitResult(
    JourneyState(
      config: config,
      position: position,
      lastConfirmed: lastConfirmed,
      coverage: coverage,
      days: days,
      history: [...s.history, record],
      pauses: s.pauses,
      committedIds: [...s.committedIds, c.sessionId],
      completedAt: completedAt,
    ),
    newlyConfirmed: confirmedCount,
    completedNow: completedNow,
  );
}

/// Splits [seconds] that ended at [end] between the days they fell on,
/// so time over midnight goes half to each day.
Map<String, int> journeySplitByDay(DateTime end, int seconds) {
  final out = <String, int>{};
  if (seconds <= 0) return out;
  var remaining = seconds;
  var cursor = end;
  while (remaining > 0) {
    final key = journeyDayKey(cursor);
    final dayStart = journeyDayStart(key);
    final inDay = cursor.difference(dayStart).inSeconds;
    final take = inDay >= remaining || inDay <= 0 ? remaining : inDay;
    out[key] = (out[key] ?? 0) + take;
    remaining -= take;
    cursor = dayStart.subtract(const Duration(seconds: 1));
  }
  return out;
}

/// A session with the physical mushaf (the user's own word). Time always
/// counts; ayahs only when the user gave a range and confirmed it, and the
/// position moves only when asked to.
JourneyCommit journeyMushafEntry({
  required String id,
  required DateTime date,
  required int minutes,
  QuranRange? range,
  bool confirmRange = false,
  required DateTime now,
}) {
  final sameDay = journeyDayKey(date) == journeyDayKey(now);
  final endedAt = sameDay
      ? now
      : DateTime(date.year, date.month, date.day, 23, 59);
  final seconds = minutes.clamp(1, 600) * 60;
  return JourneyCommit(
    sessionId: id,
    mode: null,
    source: JourneySessionSource.mushaf,
    outcome: JourneySessionOutcome.mushaf,
    startedAt: endedAt.subtract(Duration(seconds: seconds)),
    endedAt: endedAt,
    daySeconds: {journeyDayKey(date): seconds},
    confirmFrom: confirmRange ? range?.start : null,
    confirmTo: confirmRange ? range?.end : null,
  );
}

/// Pauses or resumes the whole journey: paused days are neither done nor
/// missed, and nothing is owed afterwards.
JourneyState setJourneyPaused(JourneyState s, bool paused, DateTime now) {
  if (s.isCompleted) return s;
  final today = journeyDayKey(now);
  final pauses = [...s.pauses];
  final open = pauses.isNotEmpty && pauses.last.toDay == null;
  if (paused && !open) pauses.add(JourneyPause(today));
  if (!paused && open) {
    pauses[pauses.length - 1] = JourneyPause(pauses.last.fromDay, today);
  }
  return s.copyWith(
    pauses: pauses,
    config: s.config.copyWith(
      status: paused ? JourneyStatus.paused : JourneyStatus.active,
      updatedAt: now,
    ),
  );
}

bool journeyDayPaused(JourneyState s, String dayKey) {
  for (final p in s.pauses) {
    if (dayKey.compareTo(p.fromDay) >= 0 &&
        (p.toDay == null || dayKey.compareTo(p.toDay!) < 0)) {
      return true;
    }
  }
  return false;
}

/// Days the goal was reached.
List<String> journeyCompletedDays(JourneyState s) => [
  for (final d in s.days.values)
    if (d.completed) d.dayKey,
]..sort();

/// Days before [today] since the journey began, active, not paused and
/// without the goal reached (a day with some time is "partial", not
/// skipped; both are listed by [journeyMissedDays]).
List<String> journeyMissedDays(JourneyState s, DateTime today) {
  final out = <String>[];
  var day = journeyDayStart(journeyDayKey(s.config.createdAt));
  final end = journeyDayStart(journeyDayKey(today));
  final stop = s.completedAt == null
      ? end
      : journeyDayStart(journeyDayKey(s.completedAt!));
  while (day.isBefore(end) && day.isBefore(stop)) {
    final key = journeyDayKey(day);
    final d = s.days[key];
    if (!journeyDayPaused(s, key) && (d == null || !d.completed)) out.add(key);
    day = DateTime(day.year, day.month, day.day + 1);
  }
  return out;
}

/// Days with no time at all (subset of [journeyMissedDays]).
List<String> journeySkippedDays(JourneyState s, DateTime today) => [
  for (final k in journeyMissedDays(s, today))
    if ((s.days[k]?.activeSeconds ?? 0) == 0) k,
];

/// What is left of today's target; never more than the target (no debt
/// from missed days).
int journeySecondsLeftToday(
  JourneyState s,
  DateTime now, {
  int liveSeconds = 0,
}) {
  final day = journeyDayOf(s, journeyDayKey(now));
  final left = day.goalSeconds - day.activeSeconds - liveSeconds;
  return left < 0 ? 0 : left;
}

/// Confirmed ayahs inside the journey's range.
int journeyCoveredInRange(QuranData data, JourneyState s) => s.coverage.countIn(
  data.indexOf(s.config.range.start),
  data.indexOf(s.config.range.end),
);

int journeyRangeLength(QuranData data, QuranRange r) =>
    data.indexOf(r.end) - data.indexOf(r.start) + 1;
