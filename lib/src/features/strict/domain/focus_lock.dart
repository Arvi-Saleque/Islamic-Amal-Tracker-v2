import 'dart:convert';

import '../../focus/domain/focus_timer.dart';
import 'salah_lock.dart';

/// Focus lock (phase 5b): while a focus timer runs, or during routine times
/// the user picked, the chosen apps are covered by a lock screen. Pure
/// rules: the settings and the concrete windows.

/// How hard "Open anyway" is.
enum StrictDifficulty {
  /// A question and a short wait; the app opens for a few minutes.
  soft('soft'),

  /// Type a sentence and wait; a few times a day.
  medium('medium'),

  /// Only the mentor's code opens an app (phase 6c-2; needs a mentor).
  hard('hard');

  const StrictDifficulty(this.value);

  final String value;

  static StrictDifficulty fromValue(Object? value) => switch (value) {
    'soft' => StrictDifficulty.soft,
    'hard' => StrictDifficulty.hard,
    _ => StrictDifficulty.medium,
  };

  /// Hard needs a mentor's code on this phone; without one it acts as
  /// medium (so a removed mentor never leaves the student locked out).
  StrictDifficulty effective({required bool hasMentorCode}) =>
      this == StrictDifficulty.hard && !hasMentorCode
      ? StrictDifficulty.medium
      : this;
}

/// The numbers of each difficulty (the lock screen enforces them).
class StrictUnlockRule {
  const StrictUnlockRule({
    required this.needsSentence,
    required this.waitSeconds,
    required this.unlockMinutes,
    required this.maxPerDay,
    this.mentorCode = false,
  });

  /// Hard: the mentor's 6-digit code instead of a sentence.
  final bool mentorCode;
  final bool needsSentence;
  final int waitSeconds;
  final int unlockMinutes;
  final int maxPerDay;

  static StrictUnlockRule of(StrictDifficulty difficulty) =>
      switch (difficulty) {
        StrictDifficulty.soft => const StrictUnlockRule(
          needsSentence: false,
          waitSeconds: 10,
          unlockMinutes: 5,
          maxPerDay: 20,
        ),
        StrictDifficulty.medium => const StrictUnlockRule(
          needsSentence: true,
          waitSeconds: 30,
          unlockMinutes: 10,
          maxPerDay: 3,
        ),
        StrictDifficulty.hard => const StrictUnlockRule(
          needsSentence: false,
          waitSeconds: 0,
          unlockMinutes: 10,
          maxPerDay: 20,
          mentorCode: true,
        ),
      };
}

/// The synced setting (key [focusLockSettingKey]). Off until the user
/// turns it on.
class FocusLockSettings {
  const FocusLockSettings({
    this.on = false,
    this.timer = true,
    this.times = const {},
    this.difficulty = StrictDifficulty.medium,
    this.dnd = true,
  });

  final bool on;

  /// Do Not Disturb during the lock (phase 5c; needs DND access).
  final bool dnd;

  /// Lock while a focus timer runs (its work rounds).
  final bool timer;

  /// Routine times (`RoutineTimeKey.value`) locked for their whole window.
  final Set<String> times;
  final StrictDifficulty difficulty;

  FocusLockSettings copyWith({
    bool? on,
    bool? timer,
    Set<String>? times,
    StrictDifficulty? difficulty,
    bool? dnd,
  }) => FocusLockSettings(
    on: on ?? this.on,
    timer: timer ?? this.timer,
    times: times ?? this.times,
    difficulty: difficulty ?? this.difficulty,
    dnd: dnd ?? this.dnd,
  );

  FocusLockSettings withTime(String key, bool locked) =>
      copyWith(times: locked ? {...times, key} : ({...times}..remove(key)));

  String encode() => jsonEncode({
    'on': on,
    'timer': timer,
    'times': times.toList()..sort(),
    'difficulty': difficulty.value,
    'dnd': dnd,
  });

  static FocusLockSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return const FocusLockSettings();
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return const FocusLockSettings();
      final times = json['times'];
      return FocusLockSettings(
        on: json['on'] == true,
        timer: json['timer'] != false,
        times: {
          if (times is List)
            for (final t in times)
              if (t is String && t.isNotEmpty) t,
        },
        difficulty: StrictDifficulty.fromValue(json['difficulty']),
        dnd: json['dnd'] != false,
      );
    } catch (_) {
      return const FocusLockSettings();
    }
  }
}

const focusLockSettingKey = 'focus_lock';

/// Longest a stopwatch timer locks before the app refreshes the plan.
const focusLockStopwatchHours = 4;

/// One concrete focus lock window.
class FocusLockWindow {
  const FocusLockWindow({
    required this.id,
    required this.title,
    required this.day,
    required this.start,
    required this.end,
    this.source = '',
  });

  final String id;
  final String title;
  final DateTime day;
  final DateTime start;
  final DateTime end;

  /// `timer:<session id>` for a running timer (native drops it once the
  /// timer is paused or stopped), else empty.
  final String source;

  Map<String, Object> toJson() => {
    'id': id,
    'prayer': '',
    'day': strictDayKey(day),
    'startMs': start.millisecondsSinceEpoch,
    'endMs': end.millisecondsSinceEpoch,
    'title': title,
    'source': source,
  };
}

/// The windows of a running timer from [now]: each work round still ahead
/// for a pomodoro (breaks stay free), the time left for a countdown or a
/// block timer, [focusLockStopwatchHours] for a stopwatch. Nothing when
/// paused, stopped or finished.
List<FocusLockWindow> focusTimerWindows(
  FocusTimerState? state, {
  required DateTime now,
  required String title,
}) {
  if (state == null || state.stoppedAt != null || state.isPaused) {
    return const [];
  }
  if (state.isFinished(now)) return const [];
  final day = DateTime(now.year, now.month, now.day);
  final source = 'timer:${state.id}';
  FocusLockWindow window(int index, DateTime start, DateTime end) =>
      FocusLockWindow(
        id: '$source:$index',
        title: title,
        day: day,
        start: start,
        end: end,
        source: source,
      );

  if (state.mode == FocusMode.pomodoro) {
    final elapsed = state.runningSeconds(now);
    final windows = <FocusLockWindow>[];
    var index = 0;
    for (final phase in pomodoroPhases(state.pomodoro)) {
      if (!phase.isWork) continue;
      if (phase.end <= elapsed) continue;
      final from = phase.start > elapsed ? phase.start - elapsed : 0;
      windows.add(
        window(
          index++,
          now.add(Duration(seconds: from)),
          now.add(Duration(seconds: phase.end - elapsed)),
        ),
      );
    }
    return windows;
  }
  final left = state.secondsLeft(now);
  if (left == null) {
    return [
      window(0, now, now.add(const Duration(hours: focusLockStopwatchHours))),
    ];
  }
  if (left <= 0) return const [];
  return [window(0, now, now.add(Duration(seconds: left)))];
}

/// One routine time on one day, as the provider resolves it.
class FocusLockTimeSpan {
  const FocusLockTimeSpan({
    required this.key,
    required this.title,
    required this.day,
    required this.start,
    required this.end,
  });

  final String key;
  final String title;
  final DateTime day;
  final DateTime start;
  final DateTime end;
}

/// The windows of the picked routine times that are not over at [now].
List<FocusLockWindow> focusTimeWindows({
  required FocusLockSettings settings,
  required Iterable<FocusLockTimeSpan> spans,
  required DateTime now,
}) {
  final windows = <FocusLockWindow>[
    for (final s in spans)
      if (settings.times.contains(s.key) &&
          s.end.isAfter(s.start) &&
          s.end.isAfter(now))
        FocusLockWindow(
          id: '${s.key}@${strictDayKey(s.day)}',
          title: s.title,
          day: s.day,
          start: s.start,
          end: s.end,
        ),
  ];
  windows.sort((a, b) => a.start.compareTo(b.start));
  return windows;
}
