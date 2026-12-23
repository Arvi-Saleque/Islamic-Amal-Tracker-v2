import 'dart:convert';
import 'dart:math' as math;

import '../../quran/domain/quran_models.dart';
import '../../quran/domain/quran_reading_time.dart';
import 'journey_models.dart';

/// Daily Quran Journey J2: how long ayahs take for this person, learned
/// from their own valid sessions. A plain local average, no AI. Every
/// figure it gives is an estimate and is shown as one ("about"), never as
/// "3 minutes = 10-12 ayahs".

/// What is timed: reading Arabic, Arabic with its meaning, listening, or
/// reading along with the recitation.
enum JourneyPaceKind { arabic, arabicTranslation, listen, listenAlong }

JourneyPaceKind journeyPaceKindOf(JourneyMode mode) => switch (mode) {
  JourneyMode.read => JourneyPaceKind.arabic,
  JourneyMode.readTranslation => JourneyPaceKind.arabicTranslation,
  JourneyMode.listen => JourneyPaceKind.listen,
  JourneyMode.listenAlong => JourneyPaceKind.listenAlong,
};

/// Starting paces before anything is learned, in seconds per Arabic word
/// (and per translation word). Arabic reading follows the app's own
/// 65 words a minute (`quran_reading_time.dart`); recitation is slower
/// (tartil, about 50 words a minute); a Bangla meaning is read at about
/// 120 words a minute.
const journeyDefaultArabicSecondsPerWord = 60 / quranWordsPerMinute;
const journeyDefaultRecitationSecondsPerWord = 60 / 50;
const journeyDefaultTranslationSecondsPerWord = 60 / 120;

/// Paces outside these are not believed (a tap-through, a phone left on).
const journeyMinSecondsPerWord = 0.25;
const journeyMaxSecondsPerWord = 6.0;

/// How many valid sessions before an estimate is called "learned".
const journeyCalibrationSessions = 3;

/// Why a session's timing is not used to learn the pace.
enum JourneySampleFault {
  tooShort,
  tooFast,
  tooSlow,
  interrupted,
  inactivity,
  background,
  buffering,
  call,
  rapidNavigation,
  recovered,
}

/// The tags a running session collects (kept in the live session), mapped
/// to faults.
JourneySampleFault? journeySampleFaultOfTag(String tag) => switch (tag) {
  'interrupted' => JourneySampleFault.interrupted,
  'inactivity' => JourneySampleFault.inactivity,
  'background' => JourneySampleFault.background,
  'buffering' => JourneySampleFault.buffering,
  'call' => JourneySampleFault.call,
  'rapid' => JourneySampleFault.rapidNavigation,
  'recovered' => JourneySampleFault.recovered,
  _ => null,
};

/// One finished session's timing.
class JourneyPaceSample {
  const JourneyPaceSample({
    required this.kind,
    required this.seconds,
    required this.arabicWords,
    this.translationWords = 0,
    this.ayahs = 0,
    this.tags = const [],
  });

  final JourneyPaceKind kind;
  final int seconds;
  final int arabicWords;
  final int translationWords;
  final int ayahs;
  final List<String> tags;

  /// The faults that keep this sample out of the learning (empty = valid).
  List<JourneySampleFault> faults() {
    final out = <JourneySampleFault>[
      for (final t in tags) ?journeySampleFaultOfTag(t),
    ];
    if (seconds < 20 || arabicWords < 8 || ayahs < 1) {
      out.add(JourneySampleFault.tooShort);
    }
    if (arabicWords > 0) {
      final spw = secondsPerArabicWord(
        translationSecondsPerWord: kind == JourneyPaceKind.arabicTranslation
            ? journeyDefaultTranslationSecondsPerWord
            : 0,
      );
      if (spw < journeyMinSecondsPerWord) out.add(JourneySampleFault.tooFast);
      if (spw > journeyMaxSecondsPerWord) out.add(JourneySampleFault.tooSlow);
    }
    return out;
  }

  bool get isValid => faults().isEmpty;

  /// Seconds per Arabic word once the translation's share is taken out.
  double secondsPerArabicWord({double translationSecondsPerWord = 0}) {
    final rest = seconds - translationWords * translationSecondsPerWord;
    return math.max(rest, seconds * 0.3) / arabicWords;
  }
}

/// One kind's learned pace.
class JourneyPaceEntry {
  const JourneyPaceEntry({this.secondsPerWord, this.samples = 0});

  /// Null = nothing learned yet (the default is used).
  final double? secondsPerWord;
  final int samples;

  Map<String, Object?> toJson() => {'spw': ?secondsPerWord, 'n': samples};

  static JourneyPaceEntry fromJson(Object? json) {
    if (json is! Map) return const JourneyPaceEntry();
    final spw = json['spw'];
    final n = json['n'];
    return JourneyPaceEntry(
      secondsPerWord: spw is num
          ? spw.toDouble().clamp(
              journeyMinSecondsPerWord,
              journeyMaxSecondsPerWord,
            )
          : null,
      samples: n is int && n > 0 ? n : 0,
    );
  }
}

/// How sure an estimate is.
enum JourneyPaceConfidence { starting, learning, learned }

/// The person's paces, per kind. Each valid session moves the pace toward
/// what it measured: strongly while it is new (the first sessions mostly
/// replace the default), then slowly (one odd day changes little).
class JourneyPaceModel {
  const JourneyPaceModel({
    this.entries = const {},
    this.recitationByReciter = const {},
  });

  final Map<JourneyPaceKind, JourneyPaceEntry> entries;

  /// Seconds per word heard, by reciter, from complete ayahs played (J3).
  final Map<String, JourneyPaceEntry> recitationByReciter;

  static const version = 1;

  JourneyPaceEntry entryOf(JourneyPaceKind kind) =>
      entries[kind] ?? const JourneyPaceEntry();

  JourneyPaceConfidence confidenceOf(
    JourneyPaceKind kind, {
    String? reciterId,
  }) {
    var n = entryOf(kind).samples;
    if (reciterId != null &&
        (kind == JourneyPaceKind.listen ||
            kind == JourneyPaceKind.listenAlong)) {
      n = math.max(n, recitationByReciter[reciterId]?.samples ?? 0);
    }
    if (n == 0) return JourneyPaceConfidence.starting;
    if (n < journeyCalibrationSessions) return JourneyPaceConfidence.learning;
    return JourneyPaceConfidence.learned;
  }

  /// Seconds per Arabic word for [kind]; for listening, the reciter's
  /// measured pace comes first.
  double secondsPerWord(JourneyPaceKind kind, {String? reciterId}) {
    if (kind == JourneyPaceKind.listen || kind == JourneyPaceKind.listenAlong) {
      final r = reciterId == null ? null : recitationByReciter[reciterId];
      if (r?.secondsPerWord != null) return r!.secondsPerWord!;
    }
    final learned = entryOf(kind).secondsPerWord;
    if (learned != null) return learned;
    return switch (kind) {
      JourneyPaceKind.arabic ||
      JourneyPaceKind.arabicTranslation => journeyDefaultArabicSecondsPerWord,
      JourneyPaceKind.listen ||
      JourneyPaceKind.listenAlong => journeyDefaultRecitationSecondsPerWord,
    };
  }

  static double _blend(double? old, int n, double measured) {
    if (old == null || n == 0) return measured;
    // 1/2, 1/3, 1/4 while calibrating, then 1/5 for good.
    final weight = 1 / math.min(n + 1, 5);
    return old + (measured - old) * weight;
  }

  /// [sample] learned when valid; else the model as it was.
  JourneyPaceModel learn(JourneyPaceSample sample) {
    if (!sample.isValid) return this;
    final measured = sample
        .secondsPerArabicWord(
          translationSecondsPerWord:
              sample.kind == JourneyPaceKind.arabicTranslation
              ? journeyDefaultTranslationSecondsPerWord
              : 0,
        )
        .clamp(journeyMinSecondsPerWord, journeyMaxSecondsPerWord);
    final e = entryOf(sample.kind);
    return JourneyPaceModel(
      entries: {
        ...entries,
        sample.kind: JourneyPaceEntry(
          secondsPerWord: _blend(e.secondsPerWord, e.samples, measured),
          samples: e.samples + 1,
        ),
      },
      recitationByReciter: recitationByReciter,
    );
  }

  /// A recited ayah heard from start to end (J3): [seconds] of audio for
  /// [words] words. Ayahs under 3 words are skipped (their length is
  /// mostly the pause).
  JourneyPaceModel learnRecitation(
    String reciterId,
    int words,
    double seconds,
  ) {
    if (words < 3 || seconds <= 0) return this;
    final spw = seconds / words;
    if (spw < journeyMinSecondsPerWord || spw > journeyMaxSecondsPerWord) {
      return this;
    }
    final e = recitationByReciter[reciterId] ?? const JourneyPaceEntry();
    return JourneyPaceModel(
      entries: entries,
      recitationByReciter: {
        ...recitationByReciter,
        reciterId: JourneyPaceEntry(
          secondsPerWord: _blend(e.secondsPerWord, e.samples, spw),
          samples: e.samples + 1,
        ),
      },
    );
  }

  Map<String, Object?> toJson() => {
    'v': version,
    'kinds': {for (final e in entries.entries) e.key.name: e.value.toJson()},
    'reciters': {
      for (final e in recitationByReciter.entries) e.key: e.value.toJson(),
    },
  };

  String encode() => jsonEncode(toJson());

  static JourneyPaceModel decode(String? raw) {
    if (raw == null || raw.isEmpty) return const JourneyPaceModel();
    try {
      return fromJson(jsonDecode(raw));
    } on FormatException {
      return const JourneyPaceModel();
    }
  }

  static JourneyPaceModel fromJson(Object? json) {
    if (json is! Map || json['v'] != version) return const JourneyPaceModel();
    final kinds = json['kinds'];
    final reciters = json['reciters'];
    return JourneyPaceModel(
      entries: {
        if (kinds is Map)
          for (final k in JourneyPaceKind.values)
            if (kinds[k.name] != null)
              k: JourneyPaceEntry.fromJson(kinds[k.name]),
      },
      recitationByReciter: {
        if (reciters is Map)
          for (final e in reciters.entries)
            if (e.key is String)
              e.key as String: JourneyPaceEntry.fromJson(e.value),
      },
    );
  }
}

/// Words of a translation text (spaces; footnote marks don't count).
int journeyTranslationWords(String? text) {
  if (text == null) return 0;
  final plain = text
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\[[^\]]*\]'), ' ');
  return plain.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
}

/// Seconds one ayah is expected to take.
double journeyAyahSeconds(
  QuranData data,
  int index,
  JourneyPaceModel model,
  JourneyPaceKind kind, {
  String? reciterId,
  String? Function(int index)? translationAt,
}) {
  final words = quranWordsBetween(data, index, index);
  var s = words * model.secondsPerWord(kind, reciterId: reciterId);
  if (kind == JourneyPaceKind.arabicTranslation && translationAt != null) {
    s +=
        journeyTranslationWords(translationAt(index)) *
        journeyDefaultTranslationSecondsPerWord;
  }
  if (kind == JourneyPaceKind.listenAlong) {
    // Following the text adds a little: a glance back, a pause.
    s *= 1.05;
  }
  // Even a two-word ayah takes a moment.
  return math.max(s, 2.0);
}

/// "About how far" today's target goes from [from]: whole ayahs only (an
/// ayah is never cut), a low and high count, and how sure it is.
class JourneyEstimate {
  const JourneyEstimate({
    required this.ayahs,
    required this.lowAyahs,
    required this.highAyahs,
    required this.end,
    required this.seconds,
    required this.confidence,
    required this.reachesRangeEnd,
  });

  /// Expected whole ayahs (at least 1, unless the range is done).
  final int ayahs;
  final int lowAyahs;
  final int highAyahs;

  /// The ayah the target is expected to end on.
  final QuranRef end;

  /// Expected seconds of those [ayahs] (they may pass the target a little,
  /// since the last ayah is finished).
  final double seconds;
  final JourneyPaceConfidence confidence;

  /// The range would end before the target is used up.
  final bool reachesRangeEnd;
}

JourneyEstimate journeyEstimate({
  required QuranData data,
  required QuranRange range,
  required QuranRef from,
  required int targetSeconds,
  required JourneyPaceModel model,
  required JourneyPaceKind kind,
  String? reciterId,
  String? Function(int index)? translationAt,
}) {
  final first = data.indexOf(from);
  final last = data.indexOf(range.end);
  final confidence = model.confidenceOf(kind, reciterId: reciterId);
  // The band narrows as the pace is learned.
  final spread = switch (confidence) {
    JourneyPaceConfidence.starting => 0.35,
    JourneyPaceConfidence.learning => 0.25,
    JourneyPaceConfidence.learned => 0.15,
  };
  int countFor(double budget) {
    var n = 0;
    var used = 0.0;
    for (var i = first; i <= last; i++) {
      final s = journeyAyahSeconds(
        data,
        i,
        model,
        kind,
        reciterId: reciterId,
        translationAt: translationAt,
      );
      // An ayah that starts before the budget is spent is finished.
      if (used >= budget && n > 0) break;
      used += s;
      n++;
    }
    return n;
  }

  final n = countFor(targetSeconds.toDouble());
  var seconds = 0.0;
  for (var i = first; i < first + n; i++) {
    seconds += journeyAyahSeconds(
      data,
      i,
      model,
      kind,
      reciterId: reciterId,
      translationAt: translationAt,
    );
  }
  final end = n == 0 ? from : data.refAt(first + n - 1);
  return JourneyEstimate(
    ayahs: n,
    lowAyahs: math.max(1, countFor(targetSeconds * (1 - spread))),
    highAyahs: countFor(targetSeconds * (1 + spread)),
    end: end,
    seconds: seconds,
    confidence: confidence,
    reachesRangeEnd: first + n - 1 >= last && seconds < targetSeconds,
  );
}

/// Expected seconds left to the range's end from [from].
double journeySecondsToEnd({
  required QuranData data,
  required QuranRange range,
  required QuranRef from,
  required JourneyPaceModel model,
  required JourneyPaceKind kind,
  String? reciterId,
}) {
  final first = data.indexOf(from);
  final last = data.indexOf(range.end);
  if (last < first) return 0;
  // Word totals are cached, so this is one subtraction per call.
  final words = quranWordsBetween(data, first, last);
  final ayahs = last - first + 1;
  final perWord = model.secondsPerWord(kind, reciterId: reciterId);
  final base = math.max(words * perWord, ayahs * 2.0);
  return kind == JourneyPaceKind.listenAlong ? base * 1.05 : base;
}

/// When the journey is expected to end at [dailySeconds] a day, from
/// [today] (counted as day one if today's target is not done yet).
class JourneyFinishEstimate {
  const JourneyFinishEstimate({required this.days, required this.date});

  final int days;
  final DateTime date;

  /// How to say it without false precision: days up to two weeks, weeks
  /// up to two months, then months.
  ({String unit, int amount}) rounded() {
    if (days <= 14) return (unit: 'days', amount: days);
    if (days <= 60) return (unit: 'weeks', amount: (days / 7).round());
    return (unit: 'months', amount: (days / 30).round());
  }
}

JourneyFinishEstimate journeyFinishEstimate({
  required double secondsLeft,
  required int dailySeconds,
  required DateTime today,
  int doneToday = 0,
}) {
  if (secondsLeft <= 0 || dailySeconds <= 0) {
    return JourneyFinishEstimate(
      days: 0,
      date: DateTime(today.year, today.month, today.day),
    );
  }
  final todayRoom = math.max(0, dailySeconds - doneToday);
  final afterToday = math.max(0.0, secondsLeft - todayRoom);
  final days = (todayRoom > 0 ? 1 : 0) + (afterToday / dailySeconds).ceil();
  final startOffset = todayRoom > 0 ? -1 : 0;
  final total = math.max<int>(days, 1);
  return JourneyFinishEstimate(
    days: total,
    date: DateTime(today.year, today.month, today.day + total + startOffset),
  );
}
