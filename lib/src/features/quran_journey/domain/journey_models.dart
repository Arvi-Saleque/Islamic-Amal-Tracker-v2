import 'dart:convert';
import 'dart:typed_data';

import '../../quran/domain/quran_models.dart';

/// Daily Quran Journey J1: what a journey is and what has happened on it.
/// Plain data with JSON; the rules are in `journey_engine.dart`.
///
/// Storage is local-first and per account (`journey_store.dart`); the JSON
/// carries ids, a version and timestamps so it can move to the cloud later
/// without a new format.

/// What the journey covers.
enum JourneyScope { wholeQuran, surah, juz, custom }

/// How the user goes through it; the default is listen-along (the owner,
/// 2026-12-24).
enum JourneyMode { read, readTranslation, listen, listenAlong }

enum JourneyStatus { active, paused, completed }

/// How a session ended.
enum JourneySessionOutcome { finished, abandoned, recovered, mushaf }

/// Where a session came from.
enum JourneySessionSource { app, lockScreen, notification, mushaf, oneAyah }

/// Daily target choices: 2/3/5/10 minutes or a custom 1-30; default 3.
const journeyPresetMinutes = [2, 3, 5, 10];
const journeyDefaultMinutes = 3;
const journeyMinMinutes = 1;
const journeyMaxMinutes = 30;

int journeyClampMinutes(int minutes) =>
    minutes.clamp(journeyMinMinutes, journeyMaxMinutes);

T _enum<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

List<int> _refJson(QuranRef r) => [r.surah, r.ayah];

QuranRef? _refFrom(Object? json) {
  if (json is List && json.length == 2 && json[0] is int && json[1] is int) {
    return QuranRef(json[0] as int, json[1] as int);
  }
  return null;
}

DateTime? _time(Object? json) =>
    json is String ? DateTime.tryParse(json)?.toLocal() : null;

String _timeJson(DateTime t) => t.toUtc().toIso8601String();

int _int(Object? v) => v is int ? v : (v is num ? v.toInt() : 0);

/// The reminder wish stored with the journey; J4 schedules it through the
/// app's reminder system.
class JourneyReminderPref {
  const JourneyReminderPref({
    this.enabled = false,
    this.minuteOfDay,
    this.prayer,
    this.offsetMinutes = 0,
    this.weekdays = const [1, 2, 3, 4, 5, 6, 7],
    this.style = 'gentle',
    this.afterIsha = false,
  });

  final bool enabled;

  /// A fixed time (minutes after midnight), or null when tied to [prayer].
  final int? minuteOfDay;

  /// 'fajr', 'dhuhr', 'asr', 'maghrib' or 'isha' with [offsetMinutes]
  /// (negative = before), when the time follows a prayer.
  final String? prayer;
  final int offsetMinutes;

  /// ISO weekdays, 1 = Monday.
  final List<int> weekdays;

  /// 'silent', 'gentle' or 'strong', like the app's other reminders.
  final String style;

  /// A second, soft reminder after Isha when the day is not done. Off
  /// unless turned on (the owner, 2026-12-24).
  final bool afterIsha;

  Map<String, Object?> toJson() => {
    'on': enabled,
    if (minuteOfDay != null) 'min': minuteOfDay,
    if (prayer != null) 'prayer': prayer,
    if (offsetMinutes != 0) 'off': offsetMinutes,
    'days': weekdays,
    'style': style,
    if (afterIsha) 'isha': true,
  };

  static JourneyReminderPref fromJson(Object? json) {
    if (json is! Map) return const JourneyReminderPref();
    final days = json['days'];
    return JourneyReminderPref(
      enabled: json['on'] == true,
      minuteOfDay: json['min'] is int ? json['min'] as int : null,
      prayer: json['prayer'] is String ? json['prayer'] as String : null,
      offsetMinutes: _int(json['off']),
      weekdays: days is List
          ? [
              for (final d in days)
                if (d is int && d >= 1 && d <= 7) d,
            ]
          : const [1, 2, 3, 4, 5, 6, 7],
      style: json['style'] is String ? json['style'] as String : 'gentle',
      afterIsha: json['isha'] == true,
    );
  }

  JourneyReminderPref copyWith({
    bool? enabled,
    int? minuteOfDay,
    bool clearMinute = false,
    String? prayer,
    bool clearPrayer = false,
    int? offsetMinutes,
    List<int>? weekdays,
    String? style,
    bool? afterIsha,
  }) => JourneyReminderPref(
    enabled: enabled ?? this.enabled,
    minuteOfDay: clearMinute ? null : minuteOfDay ?? this.minuteOfDay,
    prayer: clearPrayer ? null : prayer ?? this.prayer,
    offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    weekdays: weekdays ?? this.weekdays,
    style: style ?? this.style,
    afterIsha: afterIsha ?? this.afterIsha,
  );
}

/// One journey: which part of the Quran, how long a day, how.
class JourneyConfig {
  const JourneyConfig({
    required this.id,
    required this.accountId,
    required this.scope,
    required this.range,
    required this.dailySeconds,
    this.mode = JourneyMode.listenAlong,
    this.translationId,
    this.reciterId,
    this.reminder = const JourneyReminderPref(),
    required this.createdAt,
    required this.updatedAt,
    this.status = JourneyStatus.active,
    this.scopeNumber,
  });

  final String id;

  /// The account it belongs to; 'guest' when signed out.
  final String accountId;
  final JourneyScope scope;

  /// The surah or juz number for those scopes.
  final int? scopeNumber;
  final QuranRange range;
  final int dailySeconds;
  final JourneyMode mode;

  /// Null = the reader's own choice.
  final String? translationId;
  final String? reciterId;
  final JourneyReminderPref reminder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final JourneyStatus status;

  int get dailyMinutes => (dailySeconds / 60).round();

  Map<String, Object?> toJson() => {
    'id': id,
    'account': accountId,
    'scope': scope.name,
    if (scopeNumber != null) 'n': scopeNumber,
    'start': _refJson(range.start),
    'end': _refJson(range.end),
    'daily': dailySeconds,
    'mode': mode.name,
    if (translationId != null) 'tr': translationId,
    if (reciterId != null) 'reciter': reciterId,
    'reminder': reminder.toJson(),
    'created': _timeJson(createdAt),
    'updated': _timeJson(updatedAt),
    'status': status.name,
  };

  static JourneyConfig? fromJson(Object? json) {
    if (json is! Map) return null;
    final start = _refFrom(json['start']);
    final end = _refFrom(json['end']);
    final id = json['id'];
    if (start == null || end == null || id is! String) return null;
    final created = _time(json['created']) ?? DateTime.now();
    return JourneyConfig(
      id: id,
      accountId: '${json['account'] ?? 'guest'}',
      scope: _enum(JourneyScope.values, json['scope'], JourneyScope.custom),
      scopeNumber: json['n'] is int ? json['n'] as int : null,
      range: QuranRange(start, end),
      dailySeconds: _int(json['daily']).clamp(60, journeyMaxMinutes * 60),
      mode: _enum(JourneyMode.values, json['mode'], JourneyMode.listenAlong),
      translationId: json['tr'] is String ? json['tr'] as String : null,
      reciterId: json['reciter'] is String ? json['reciter'] as String : null,
      reminder: JourneyReminderPref.fromJson(json['reminder']),
      createdAt: created,
      updatedAt: _time(json['updated']) ?? created,
      status: _enum(JourneyStatus.values, json['status'], JourneyStatus.active),
    );
  }

  JourneyConfig copyWith({
    int? dailySeconds,
    JourneyMode? mode,
    String? translationId,
    String? reciterId,
    JourneyReminderPref? reminder,
    DateTime? updatedAt,
    JourneyStatus? status,
  }) => JourneyConfig(
    id: id,
    accountId: accountId,
    scope: scope,
    scopeNumber: scopeNumber,
    range: range,
    dailySeconds: dailySeconds ?? this.dailySeconds,
    mode: mode ?? this.mode,
    translationId: translationId ?? this.translationId,
    reciterId: reciterId ?? this.reciterId,
    reminder: reminder ?? this.reminder,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    status: status ?? this.status,
  );
}

/// The ayahs a person has really been through (confirmed), one bit each
/// over the whole Quran. Unique: confirming an ayah twice counts once.
class QuranCoverage {
  QuranCoverage(int ayahCount) : _bits = Uint8List((ayahCount + 7) >> 3);
  QuranCoverage._(this._bits);

  final Uint8List _bits;

  bool has(int index) =>
      index >= 0 &&
      (index >> 3) < _bits.length &&
      (_bits[index >> 3] & (1 << (index & 7))) != 0;

  /// Marks [first]..[last] (indexes, both included); how many were new.
  int add(int first, int last) {
    var added = 0;
    for (var i = first; i <= last; i++) {
      if (i < 0 || (i >> 3) >= _bits.length) continue;
      final mask = 1 << (i & 7);
      if (_bits[i >> 3] & mask == 0) {
        _bits[i >> 3] |= mask;
        added++;
      }
    }
    return added;
  }

  /// Confirmed ayahs in [first]..[last].
  int countIn(int first, int last) {
    var n = 0;
    for (var i = first; i <= last; i++) {
      if (has(i)) n++;
    }
    return n;
  }

  int get count => countIn(0, _bits.length * 8 - 1);

  QuranCoverage copy() => QuranCoverage._(Uint8List.fromList(_bits));

  String encode() => base64Encode(_bits);

  static QuranCoverage decode(Object? json, int ayahCount) {
    final out = QuranCoverage(ayahCount);
    if (json is! String) return out;
    try {
      final bytes = base64Decode(json);
      for (var i = 0; i < bytes.length && i < out._bits.length; i++) {
        out._bits[i] = bytes[i];
      }
    } on FormatException {
      // A damaged value: nothing confirmed rather than made-up coverage.
    }
    return out;
  }
}

/// One local calendar day of a journey.
class JourneyDay {
  const JourneyDay({
    required this.dayKey,
    required this.goalSeconds,
    this.readSeconds = 0,
    this.listenSeconds = 0,
    this.alongSeconds = 0,
    this.mushafSeconds = 0,
    this.sessions = 0,
    this.ayahsConfirmed = 0,
  });

  /// yyyy-MM-dd on the phone's clock.
  final String dayKey;

  /// The day's target as it was that day (a later change doesn't rewrite
  /// past days).
  final int goalSeconds;
  final int readSeconds;
  final int listenSeconds;
  final int alongSeconds;
  final int mushafSeconds;
  final int sessions;
  final int ayahsConfirmed;

  int get activeSeconds =>
      readSeconds + listenSeconds + alongSeconds + mushafSeconds;

  bool get completed => goalSeconds > 0 && activeSeconds >= goalSeconds;

  JourneyDay add({
    int read = 0,
    int listen = 0,
    int along = 0,
    int mushaf = 0,
    int sessions = 0,
    int ayahs = 0,
  }) => JourneyDay(
    dayKey: dayKey,
    goalSeconds: goalSeconds,
    readSeconds: readSeconds + read,
    listenSeconds: listenSeconds + listen,
    alongSeconds: alongSeconds + along,
    mushafSeconds: mushafSeconds + mushaf,
    sessions: this.sessions + sessions,
    ayahsConfirmed: ayahsConfirmed + ayahs,
  );

  Map<String, Object?> toJson() => {
    'd': dayKey,
    'g': goalSeconds,
    if (readSeconds > 0) 'r': readSeconds,
    if (listenSeconds > 0) 'l': listenSeconds,
    if (alongSeconds > 0) 'a': alongSeconds,
    if (mushafSeconds > 0) 'm': mushafSeconds,
    if (sessions > 0) 's': sessions,
    if (ayahsConfirmed > 0) 'y': ayahsConfirmed,
  };

  static JourneyDay? fromJson(Object? json) {
    if (json is! Map || json['d'] is! String) return null;
    return JourneyDay(
      dayKey: json['d'] as String,
      goalSeconds: _int(json['g']),
      readSeconds: _int(json['r']),
      listenSeconds: _int(json['l']),
      alongSeconds: _int(json['a']),
      mushafSeconds: _int(json['m']),
      sessions: _int(json['s']),
      ayahsConfirmed: _int(json['y']),
    );
  }
}

/// One session in the history (the newest [journeyHistoryLimit] kept).
class JourneySessionRecord {
  const JourneySessionRecord({
    required this.id,
    required this.startedAt,
    required this.endedAt,
    required this.mode,
    required this.source,
    required this.outcome,
    required this.seconds,
    this.from,
    this.to,
    this.credited = true,
  });

  final String id;
  final DateTime startedAt;
  final DateTime endedAt;
  final JourneyMode mode;
  final JourneySessionSource source;
  final JourneySessionOutcome outcome;
  final int seconds;

  /// The ayahs confirmed in it (null when none).
  final QuranRef? from;
  final QuranRef? to;

  /// False for an abandoned session: kept so the user can see it, but its
  /// time is not counted.
  final bool credited;

  Map<String, Object?> toJson() => {
    'id': id,
    'start': _timeJson(startedAt),
    'end': _timeJson(endedAt),
    'mode': mode.name,
    'src': source.name,
    'out': outcome.name,
    'sec': seconds,
    if (from != null) 'from': _refJson(from!),
    if (to != null) 'to': _refJson(to!),
    if (!credited) 'credited': false,
  };

  static JourneySessionRecord? fromJson(Object? json) {
    if (json is! Map || json['id'] is! String) return null;
    final start = _time(json['start']);
    if (start == null) return null;
    return JourneySessionRecord(
      id: json['id'] as String,
      startedAt: start,
      endedAt: _time(json['end']) ?? start,
      mode: _enum(JourneyMode.values, json['mode'], JourneyMode.read),
      source: _enum(
        JourneySessionSource.values,
        json['src'],
        JourneySessionSource.app,
      ),
      outcome: _enum(
        JourneySessionOutcome.values,
        json['out'],
        JourneySessionOutcome.finished,
      ),
      seconds: _int(json['sec']),
      from: _refFrom(json['from']),
      to: _refFrom(json['to']),
      credited: json['credited'] != false,
    );
  }
}

/// A stretch when the whole journey was paused (end null = still paused).
class JourneyPause {
  const JourneyPause(this.fromDay, [this.toDay]);

  final String fromDay;
  final String? toDay;

  Map<String, Object?> toJson() => {'from': fromDay, 'to': ?toDay};

  static JourneyPause? fromJson(Object? json) {
    if (json is! Map || json['from'] is! String) return null;
    return JourneyPause(
      json['from'] as String,
      json['to'] is String ? json['to'] as String : null,
    );
  }
}

const journeyHistoryLimit = 60;
const journeyDayLimit = 400;
const journeyCommittedIdLimit = 200;

/// Everything about one journey: the settings and its progress.
class JourneyState {
  JourneyState({
    required this.config,
    required this.position,
    this.lastConfirmed,
    required this.coverage,
    this.days = const {},
    this.history = const [],
    this.pauses = const [],
    this.committedIds = const [],
    this.completedAt,
  });

  final JourneyConfig config;

  /// The next ayah to go through (the unfinished one); stays across days.
  final QuranRef position;

  /// The last ayah confirmed as done; null before the first.
  final QuranRef? lastConfirmed;
  final QuranCoverage coverage;

  /// Days with any time, by day key.
  final Map<String, JourneyDay> days;
  final List<JourneySessionRecord> history;
  final List<JourneyPause> pauses;

  /// Sessions already counted, so a repeated commit (a crash between two
  /// writes, a second tap) never counts twice.
  final List<String> committedIds;
  final DateTime? completedAt;

  static const version = 1;

  bool get isCompleted => config.status == JourneyStatus.completed;

  int get totalSeconds =>
      days.values.fold(0, (sum, d) => sum + d.activeSeconds);

  int secondsOf(JourneyMode? mode) => days.values.fold(
    0,
    (sum, d) =>
        sum +
        switch (mode) {
          JourneyMode.read || JourneyMode.readTranslation => d.readSeconds,
          JourneyMode.listen => d.listenSeconds,
          JourneyMode.listenAlong => d.alongSeconds,
          null => d.mushafSeconds,
        },
  );

  JourneyState copyWith({
    JourneyConfig? config,
    QuranRef? position,
    QuranRef? lastConfirmed,
    QuranCoverage? coverage,
    Map<String, JourneyDay>? days,
    List<JourneySessionRecord>? history,
    List<JourneyPause>? pauses,
    List<String>? committedIds,
    DateTime? completedAt,
  }) => JourneyState(
    config: config ?? this.config,
    position: position ?? this.position,
    lastConfirmed: lastConfirmed ?? this.lastConfirmed,
    coverage: coverage ?? this.coverage,
    days: days ?? this.days,
    history: history ?? this.history,
    pauses: pauses ?? this.pauses,
    committedIds: committedIds ?? this.committedIds,
    completedAt: completedAt ?? this.completedAt,
  );

  Map<String, Object?> toJson() {
    final dayList = days.values.toList()
      ..sort((a, b) => a.dayKey.compareTo(b.dayKey));
    final keptDays = dayList.length > journeyDayLimit
        ? dayList.sublist(dayList.length - journeyDayLimit)
        : dayList;
    return {
      'v': version,
      'config': config.toJson(),
      'pos': _refJson(position),
      if (lastConfirmed != null) 'last': _refJson(lastConfirmed!),
      'cov': coverage.encode(),
      'days': [for (final d in keptDays) d.toJson()],
      'history': [
        for (final h
            in history.length > journeyHistoryLimit
                ? history.sublist(history.length - journeyHistoryLimit)
                : history)
          h.toJson(),
      ],
      'pauses': [for (final p in pauses) p.toJson()],
      'committed': committedIds.length > journeyCommittedIdLimit
          ? committedIds.sublist(committedIds.length - journeyCommittedIdLimit)
          : committedIds,
      if (completedAt != null) 'done': _timeJson(completedAt!),
    };
  }

  String encode() => jsonEncode(toJson());

  /// Null when [json] is not a journey this version can read; the caller
  /// must then not overwrite it (it may be from a newer app).
  static JourneyState? fromJson(Object? json, {required int ayahCount}) {
    if (json is! Map) return null;
    final v = json['v'];
    if (v is! int || v > version || v < 1) return null;
    final config = JourneyConfig.fromJson(json['config']);
    final pos = _refFrom(json['pos']);
    if (config == null || pos == null) return null;
    final days = <String, JourneyDay>{};
    final rawDays = json['days'];
    if (rawDays is List) {
      for (final d in rawDays) {
        final day = JourneyDay.fromJson(d);
        if (day != null) days[day.dayKey] = day;
      }
    }
    final rawHistory = json['history'];
    final rawPauses = json['pauses'];
    final rawCommitted = json['committed'];
    return JourneyState(
      config: config,
      position: pos,
      lastConfirmed: _refFrom(json['last']),
      coverage: QuranCoverage.decode(json['cov'], ayahCount),
      days: days,
      history: rawHistory is List
          ? [for (final h in rawHistory) ?JourneySessionRecord.fromJson(h)]
          : const [],
      pauses: rawPauses is List
          ? [for (final p in rawPauses) ?JourneyPause.fromJson(p)]
          : const [],
      committedIds: rawCommitted is List
          ? [for (final c in rawCommitted) ?(c is String ? c : null)]
          : const [],
      completedAt: _time(json['done']),
    );
  }

  /// Whether [raw] is a journey from a newer app (not to be overwritten).
  static bool isNewer(String? raw) {
    if (raw == null) return false;
    try {
      final json = jsonDecode(raw);
      return json is Map && json['v'] is int && (json['v'] as int) > version;
    } on FormatException {
      return false;
    }
  }
}

/// The session running now, saved on the phone at every checkpoint so it
/// can be recovered after the app is killed.
class JourneyLiveSession {
  const JourneyLiveSession({
    required this.id,
    required this.ownerId,
    required this.journeyId,
    required this.mode,
    required this.source,
    required this.startedAt,
    required this.startPosition,
    required this.position,
    this.confirmedTo,
    this.daySeconds = const {},
    this.running = false,
    this.oneAyah = false,
    this.extended = false,
    this.checkpointAt,
    this.tags = const [],
  });

  final String id;
  final String ownerId;
  final String journeyId;
  final JourneyMode mode;
  final JourneySessionSource source;
  final DateTime startedAt;
  final QuranRef startPosition;

  /// The ayah shown now.
  final QuranRef position;

  /// The last ayah confirmed in this session (null = none yet).
  final QuranRef? confirmedTo;

  /// Active seconds counted so far, by local day (a session over midnight
  /// gives each day its own part).
  final Map<String, int> daySeconds;
  final bool running;
  final bool oneAyah;

  /// The target was reached and the user chose to go on.
  final bool extended;
  final DateTime? checkpointAt;

  /// What happened that makes the timing unreliable for learning the pace
  /// (J2): 'background', 'inactivity', 'buffering', 'call', 'rapid',
  /// 'interrupted'.
  final List<String> tags;

  int get seconds => daySeconds.values.fold(0, (a, b) => a + b);

  JourneyLiveSession copyWith({
    QuranRef? position,
    QuranRef? confirmedTo,
    Map<String, int>? daySeconds,
    bool? running,
    bool? extended,
    DateTime? checkpointAt,
    List<String>? tags,
  }) => JourneyLiveSession(
    id: id,
    ownerId: ownerId,
    journeyId: journeyId,
    mode: mode,
    source: source,
    startedAt: startedAt,
    startPosition: startPosition,
    position: position ?? this.position,
    confirmedTo: confirmedTo ?? this.confirmedTo,
    daySeconds: daySeconds ?? this.daySeconds,
    running: running ?? this.running,
    oneAyah: oneAyah,
    extended: extended ?? this.extended,
    checkpointAt: checkpointAt ?? this.checkpointAt,
    tags: tags ?? this.tags,
  );

  Map<String, Object?> toJson() => {
    'v': 1,
    'id': id,
    'owner': ownerId,
    'journey': journeyId,
    'mode': mode.name,
    'src': source.name,
    'start': _timeJson(startedAt),
    'from': _refJson(startPosition),
    'pos': _refJson(position),
    if (confirmedTo != null) 'to': _refJson(confirmedTo!),
    'days': daySeconds,
    'running': running,
    if (oneAyah) 'one': true,
    if (extended) 'ext': true,
    if (checkpointAt != null) 'cp': _timeJson(checkpointAt!),
    if (tags.isNotEmpty) 'tags': tags,
  };

  String encode() => jsonEncode(toJson());

  static JourneyLiveSession? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (json is! Map || json['v'] != 1) return null;
    final start = _time(json['start']);
    final from = _refFrom(json['from']);
    final pos = _refFrom(json['pos']);
    if (start == null || from == null || pos == null) return null;
    if (json['id'] is! String || json['journey'] is! String) return null;
    final days = <String, int>{};
    final rawDays = json['days'];
    if (rawDays is Map) {
      rawDays.forEach((k, v) {
        if (k is String && v is int && v > 0) days[k] = v;
      });
    }
    return JourneyLiveSession(
      id: json['id'] as String,
      ownerId: '${json['owner'] ?? ''}',
      journeyId: json['journey'] as String,
      mode: _enum(JourneyMode.values, json['mode'], JourneyMode.read),
      source: _enum(
        JourneySessionSource.values,
        json['src'],
        JourneySessionSource.app,
      ),
      startedAt: start,
      startPosition: from,
      position: pos,
      confirmedTo: _refFrom(json['to']),
      daySeconds: days,
      running: json['running'] == true,
      oneAyah: json['one'] == true,
      extended: json['ext'] == true,
      checkpointAt: _time(json['cp']),
      tags: json['tags'] is List
          ? [for (final t in json['tags'] as List) ?(t is String ? t : null)]
          : const [],
    );
  }
}
