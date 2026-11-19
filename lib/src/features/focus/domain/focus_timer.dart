import 'dart:convert';
import 'dart:math' as math;

/// The focus timer (phase 3a). Everything here is pure: the running state
/// is a list of run segments, and every number (time left, phase, focused
/// seconds) is computed from it and "now". So it survives the app being
/// closed or the phone restarting: the state is saved, the clock keeps
/// going.

/// How the timer runs.
enum FocusMode {
  /// Work and break rounds.
  pomodoro('pomodoro'),

  /// A fixed length.
  countdown('countdown'),

  /// Counts up until stopped.
  stopwatch('stopwatch'),

  /// Until a routine time ("my day" block) ends.
  block('block');

  const FocusMode(this.wire);

  final String wire;

  static FocusMode? fromWire(String? value) {
    for (final mode in values) {
      if (mode.wire == value) return mode;
    }
    return null;
  }
}

/// The wire name of a session the user wrote down.
const focusManualMode = 'manual';

/// Longest a session can be (the server allows 0..86400 seconds).
const focusMaxSeconds = 86400;

/// Pomodoro lengths, all changeable by the user.
class PomodoroConfig {
  const PomodoroConfig({
    this.workMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.roundsBeforeLong = 4,
    this.rounds = 4,
  });

  final int workMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;

  /// A long break after this many work rounds.
  final int roundsBeforeLong;

  /// Work rounds in total.
  final int rounds;

  /// Keeps every value in a sane range.
  PomodoroConfig get normalized => PomodoroConfig(
    workMinutes: workMinutes.clamp(1, 240),
    shortBreakMinutes: shortBreakMinutes.clamp(0, 120),
    longBreakMinutes: longBreakMinutes.clamp(0, 240),
    roundsBeforeLong: roundsBeforeLong.clamp(1, 20),
    rounds: rounds.clamp(1, 20),
  );

  Map<String, int> toJson() => {
    'work': workMinutes,
    'short': shortBreakMinutes,
    'long': longBreakMinutes,
    'every': roundsBeforeLong,
    'rounds': rounds,
  };

  static PomodoroConfig fromJson(Object? json) {
    if (json is! Map) return const PomodoroConfig();
    int read(String key, int fallback) =>
        json[key] is int ? json[key] as int : fallback;
    return PomodoroConfig(
      workMinutes: read('work', 25),
      shortBreakMinutes: read('short', 5),
      longBreakMinutes: read('long', 15),
      roundsBeforeLong: read('every', 4),
      rounds: read('rounds', 4),
    ).normalized;
  }

  @override
  bool operator ==(Object other) =>
      other is PomodoroConfig &&
      other.workMinutes == workMinutes &&
      other.shortBreakMinutes == shortBreakMinutes &&
      other.longBreakMinutes == longBreakMinutes &&
      other.roundsBeforeLong == roundsBeforeLong &&
      other.rounds == rounds;

  @override
  int get hashCode => Object.hash(
    workMinutes,
    shortBreakMinutes,
    longBreakMinutes,
    roundsBeforeLong,
    rounds,
  );
}

enum FocusPhaseKind { work, shortBreak, longBreak }

/// One phase of a pomodoro, in seconds of running time from the start.
class FocusPhase {
  const FocusPhase({
    required this.kind,
    required this.start,
    required this.length,
    required this.round,
  });

  final FocusPhaseKind kind;
  final int start;
  final int length;

  /// The work round (1-based) the phase belongs to.
  final int round;

  int get end => start + length;
  bool get isWork => kind == FocusPhaseKind.work;
}

/// The phases of a pomodoro: work, break, work, …, the last work round
/// ends it (no break after it). Breaks of 0 minutes are left out.
List<FocusPhase> pomodoroPhases(PomodoroConfig config) {
  final c = config.normalized;
  final phases = <FocusPhase>[];
  var at = 0;
  for (var round = 1; round <= c.rounds; round++) {
    phases.add(
      FocusPhase(
        kind: FocusPhaseKind.work,
        start: at,
        length: c.workMinutes * 60,
        round: round,
      ),
    );
    at += c.workMinutes * 60;
    if (round == c.rounds) break;
    final long = round % c.roundsBeforeLong == 0;
    final minutes = long ? c.longBreakMinutes : c.shortBreakMinutes;
    if (minutes == 0) continue;
    phases.add(
      FocusPhase(
        kind: long ? FocusPhaseKind.longBreak : FocusPhaseKind.shortBreak,
        start: at,
        length: minutes * 60,
        round: round,
      ),
    );
    at += minutes * 60;
  }
  return phases;
}

/// What a session is for (all optional).
class FocusLink {
  const FocusLink({
    this.label,
    this.category,
    this.goalId,
    this.taskId,
    this.timeKey,
  });

  /// Shown on the timer and the notification (task, goal or time name).
  final String? label;
  final String? category;
  final String? goalId;
  final String? taskId;
  final String? timeKey;

  bool get isEmpty =>
      category == null && goalId == null && taskId == null && timeKey == null;

  FocusLink copyWith({String? category}) => FocusLink(
    label: label,
    category: category ?? this.category,
    goalId: goalId,
    taskId: taskId,
    timeKey: timeKey,
  );

  Map<String, String?> toJson() => {
    'label': label,
    'category': category,
    'goalId': goalId,
    'taskId': taskId,
    'timeKey': timeKey,
  };

  static FocusLink fromJson(Object? json) {
    if (json is! Map) return const FocusLink();
    String? read(String key) =>
        json[key] is String ? json[key] as String : null;
    return FocusLink(
      label: read('label'),
      category: read('category'),
      goalId: read('goalId'),
      taskId: read('taskId'),
      timeKey: read('timeKey'),
    );
  }
}

/// A running (or paused) timer.
class FocusTimerState {
  const FocusTimerState({
    required this.id,
    required this.mode,
    required this.link,
    required this.segments,
    this.plannedMinutes,
    this.endAt,
    this.pomodoro = const PomodoroConfig(),
    this.interruptions = 0,
    this.stoppedAt,
  });

  /// The session id the result is saved under.
  final String id;
  final FocusMode mode;
  final FocusLink link;

  /// Run segments as [start, end] in ms since epoch; the last one has no end
  /// while running.
  final List<(int, int?)> segments;

  /// Countdown length.
  final int? plannedMinutes;

  /// Block end (wall clock); pauses do not move it.
  final DateTime? endAt;
  final PomodoroConfig pomodoro;

  /// How many times it was paused.
  final int interruptions;

  /// Set when "stop" was pressed on the notification while the app was
  /// closed; the app saves the session when it next runs.
  final DateTime? stoppedAt;

  DateTime get startedAt =>
      DateTime.fromMillisecondsSinceEpoch(segments.first.$1, isUtc: true);

  bool get isPaused => segments.isEmpty || segments.last.$2 != null;

  /// Seconds the timer has run (pauses left out) up to [now].
  int runningSeconds(DateTime now) {
    final nowMs = math.min(
      now.millisecondsSinceEpoch,
      stoppedAt?.millisecondsSinceEpoch ?? now.millisecondsSinceEpoch,
    );
    var ms = 0;
    for (final (start, end) in segments) {
      ms += math.max(0, (end ?? nowMs) - start);
    }
    return ms ~/ 1000;
  }

  /// The whole length in running seconds (null for stopwatch and block).
  int? get totalSeconds => switch (mode) {
    FocusMode.countdown => (plannedMinutes ?? 25) * 60,
    FocusMode.pomodoro => pomodoroPhases(pomodoro).last.end,
    FocusMode.stopwatch || FocusMode.block => null,
  };

  /// The planned minutes saved with the session.
  int? get sessionPlannedMinutes => switch (mode) {
    FocusMode.countdown => plannedMinutes,
    FocusMode.pomodoro =>
      pomodoro.normalized.workMinutes * pomodoro.normalized.rounds,
    FocusMode.block =>
      endAt == null
          ? null
          : math.max(1, endAt!.difference(startedAt).inMinutes),
    FocusMode.stopwatch => null,
  };

  bool isFinished(DateTime now) {
    if (stoppedAt != null) return true;
    final total = totalSeconds;
    if (total != null) return runningSeconds(now) >= total;
    if (mode == FocusMode.block && endAt != null) return !now.isBefore(endAt!);
    return runningSeconds(now) >= focusMaxSeconds;
  }

  /// The pomodoro phase at [now] (the last one when finished).
  FocusPhase? phaseAt(DateTime now) {
    if (mode != FocusMode.pomodoro) return null;
    final phases = pomodoroPhases(pomodoro);
    final elapsed = runningSeconds(now);
    for (final phase in phases) {
      if (elapsed < phase.end) return phase;
    }
    return phases.last;
  }

  /// Focused seconds up to [now]: breaks and pauses left out.
  int focusSeconds(DateTime now) {
    final elapsed = runningSeconds(now);
    final seconds = switch (mode) {
      FocusMode.pomodoro =>
        pomodoroPhases(pomodoro)
            .where((p) => p.isWork)
            .fold<int>(
              0,
              (sum, p) => sum + math.max(0, math.min(elapsed, p.end) - p.start),
            ),
      FocusMode.countdown => math.min(elapsed, totalSeconds!),
      FocusMode.block => _blockSeconds(now),
      FocusMode.stopwatch => elapsed,
    };
    return math.min(seconds, focusMaxSeconds);
  }

  /// Running time up to the block's end only.
  int _blockSeconds(DateTime now) {
    final end = endAt;
    if (end == null || now.isBefore(end)) return runningSeconds(now);
    return runningSeconds(end);
  }

  /// Seconds left in the current phase (or the whole timer), or null when
  /// it counts up.
  int? secondsLeft(DateTime now) {
    final elapsed = runningSeconds(now);
    switch (mode) {
      case FocusMode.pomodoro:
        return math.max(0, phaseAt(now)!.end - elapsed);
      case FocusMode.countdown:
        return math.max(0, totalSeconds! - elapsed);
      case FocusMode.block:
        final end = endAt;
        if (end == null) return null;
        return math.max(0, end.difference(now).inSeconds);
      case FocusMode.stopwatch:
        return null;
    }
  }

  /// 0..1 of the whole timer, or null when it counts up.
  double? progress(DateTime now) {
    final total = totalSeconds;
    if (total != null) return (runningSeconds(now) / total).clamp(0.0, 1.0);
    final end = endAt;
    if (mode == FocusMode.block && end != null) {
      final whole = end.difference(startedAt).inSeconds;
      if (whole <= 0) return 1;
      return (now.difference(startedAt).inSeconds / whole).clamp(0.0, 1.0);
    }
    return null;
  }

  /// The coming moments the timer changes (a phase ends, or it finishes),
  /// as wall-clock times from [now] while running. A block ends at its end
  /// even when paused.
  List<FocusBoundary> boundaries(DateTime now) {
    if (stoppedAt != null) return const [];
    if (mode == FocusMode.block) {
      final end = endAt;
      if (end == null || !end.isAfter(now)) return const [];
      return [FocusBoundary(at: end, next: null)];
    }
    if (isPaused) return const [];
    final elapsed = runningSeconds(now);
    DateTime at(int offset) => now.add(Duration(seconds: offset - elapsed));
    switch (mode) {
      case FocusMode.pomodoro:
        final phases = pomodoroPhases(pomodoro);
        return [
          for (var i = 0; i < phases.length; i++)
            if (phases[i].end > elapsed)
              FocusBoundary(
                at: at(phases[i].end),
                next: i + 1 < phases.length ? phases[i + 1] : null,
              ),
        ];
      case FocusMode.countdown:
        return [FocusBoundary(at: at(totalSeconds!), next: null)];
      case FocusMode.stopwatch:
        return [FocusBoundary(at: at(focusMaxSeconds), next: null)];
      case FocusMode.block:
        return const [];
    }
  }

  FocusTimerState pause(DateTime now) {
    if (isPaused) return this;
    final last = segments.last;
    return _copy(
      segments: [
        ...segments.take(segments.length - 1),
        (last.$1, now.millisecondsSinceEpoch),
      ],
      interruptions: interruptions + 1,
    );
  }

  FocusTimerState resume(DateTime now) {
    if (!isPaused) return this;
    return _copy(segments: [...segments, (now.millisecondsSinceEpoch, null)]);
  }

  FocusTimerState stop(DateTime now) =>
      _copy(stoppedAt: stoppedAt ?? now.toUtc());

  FocusTimerState _copy({
    List<(int, int?)>? segments,
    int? interruptions,
    DateTime? stoppedAt,
  }) => FocusTimerState(
    id: id,
    mode: mode,
    link: link,
    segments: segments ?? this.segments,
    plannedMinutes: plannedMinutes,
    endAt: endAt,
    pomodoro: pomodoro,
    interruptions: interruptions ?? this.interruptions,
    stoppedAt: stoppedAt ?? this.stoppedAt,
  );

  /// A new timer starting at [now].
  static FocusTimerState start({
    required String id,
    required FocusMode mode,
    required DateTime now,
    FocusLink link = const FocusLink(),
    int? plannedMinutes,
    DateTime? endAt,
    PomodoroConfig pomodoro = const PomodoroConfig(),
  }) => FocusTimerState(
    id: id,
    mode: mode,
    link: link,
    segments: [(now.millisecondsSinceEpoch, null)],
    plannedMinutes: plannedMinutes?.clamp(1, 1440),
    endAt: endAt?.toUtc(),
    pomodoro: pomodoro.normalized,
  );

  String encode() => jsonEncode({
    'v': 1,
    'id': id,
    'mode': mode.wire,
    'link': link.toJson(),
    'segments': [
      for (final (start, end) in segments) [start, end],
    ],
    'planned': plannedMinutes,
    'endAt': endAt?.millisecondsSinceEpoch,
    'pomodoro': pomodoro.toJson(),
    'interruptions': interruptions,
    'stoppedAt': stoppedAt?.millisecondsSinceEpoch,
  });

  static FocusTimerState? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return null;
      final mode = FocusMode.fromWire(json['mode'] as String?);
      final id = json['id'];
      final rawSegments = json['segments'];
      if (mode == null || id is! String || rawSegments is! List) return null;
      final segments = <(int, int?)>[
        for (final s in rawSegments)
          if (s is List && s.isNotEmpty && s[0] is int)
            (s[0] as int, s.length > 1 && s[1] is int ? s[1] as int : null),
      ];
      if (segments.isEmpty) return null;
      DateTime? time(Object? ms) => ms is int
          ? DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true)
          : null;
      return FocusTimerState(
        id: id,
        mode: mode,
        link: FocusLink.fromJson(json['link']),
        segments: segments,
        plannedMinutes: json['planned'] is int ? json['planned'] as int : null,
        endAt: time(json['endAt']),
        pomodoro: PomodoroConfig.fromJson(json['pomodoro']),
        interruptions: json['interruptions'] is int
            ? json['interruptions'] as int
            : 0,
        stoppedAt: time(json['stoppedAt']),
      );
    } catch (_) {
      return null;
    }
  }
}

/// A moment the timer changes: [next] is the phase that starts then (null
/// = the timer is finished).
class FocusBoundary {
  const FocusBoundary({required this.at, required this.next});

  final DateTime at;
  final FocusPhase? next;
}

/// The local day a session counts for: the day it started.
DateTime focusSessionDay(DateTime startedAt) {
  final local = startedAt.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// Sessions written by hand can be added, changed or removed for the last
/// 7 days (today and 6 before), like the rest of the app.
const focusEditableDays = 7;

bool focusDayEditable(DateTime day, DateTime today) {
  final d = DateTime(day.year, day.month, day.day);
  final t = DateTime(today.year, today.month, today.day);
  final oldest = DateTime(t.year, t.month, t.day - (focusEditableDays - 1));
  return !d.isAfter(t) && !d.isBefore(oldest);
}
