import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../goals/data/goals_repository.dart';
import '../../reminders/data/reminder_notification_service.dart';
import '../data/focus_timer_notifications.dart';
import '../domain/focus_timer.dart';

/// Shorter runs are not saved (a start pressed by mistake).
const focusMinimumSeconds = 60;

const _lastChoiceKey = 'focus_timer_last_choice';

/// What the start sheet remembers on this phone.
class FocusChoice {
  const FocusChoice({
    this.mode = FocusMode.pomodoro,
    this.minutes = 25,
    this.pomodoro = const PomodoroConfig(),
  });

  final FocusMode mode;

  /// Countdown length.
  final int minutes;
  final PomodoroConfig pomodoro;
}

Future<FocusChoice> readFocusChoice() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastChoiceKey);
    if (raw == null) return const FocusChoice();
    final parts = raw.split('|');
    return FocusChoice(
      mode: FocusMode.fromWire(parts[0]) ?? FocusMode.pomodoro,
      minutes: int.tryParse(parts.length > 1 ? parts[1] : '') ?? 25,
      pomodoro: parts.length > 6
          ? PomodoroConfig(
              workMinutes: int.tryParse(parts[2]) ?? 25,
              shortBreakMinutes: int.tryParse(parts[3]) ?? 5,
              longBreakMinutes: int.tryParse(parts[4]) ?? 15,
              roundsBeforeLong: int.tryParse(parts[5]) ?? 4,
              rounds: int.tryParse(parts[6]) ?? 4,
            ).normalized
          : const PomodoroConfig(),
    );
  } catch (_) {
    return const FocusChoice();
  }
}

Future<void> _saveFocusChoice(FocusChoice choice) async {
  try {
    final p = choice.pomodoro;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _lastChoiceKey,
      [
        choice.mode.wire,
        choice.minutes,
        p.workMinutes,
        p.shortBreakMinutes,
        p.longBreakMinutes,
        p.roundsBeforeLong,
        p.rounds,
      ].join('|'),
    );
  } catch (_) {}
}

FocusTimerLabels focusTimerLabels(AppLocalizations l10n) {
  final channel = ReminderNotificationChannelLabels.fromL10n(l10n);
  return FocusTimerLabels(
    title: l10n.focusTitle,
    work: l10n.focusPhaseWork,
    shortBreak: l10n.focusPhaseShortBreak,
    longBreak: l10n.focusPhaseLongBreak,
    paused: l10n.focusPaused,
    finished: l10n.focusFinishedNotice,
    pause: l10n.focusPause,
    resume: l10n.focusResume,
    stop: l10n.focusStop,
    channelName: channel.gentleName,
    channelDescription: channel.gentleDescription,
  );
}

/// The running focus timer (null = none). The state is saved on the phone,
/// so it survives the app being closed; a finished one (time up, or stopped
/// from the notification) is saved as a session by [reconcile].
final focusTimerProvider =
    NotifierProvider<FocusTimerController, FocusTimerState?>(
      FocusTimerController.new,
    );

class FocusTimerController extends Notifier<FocusTimerState?> {
  bool _saving = false;

  @override
  FocusTimerState? build() {
    void reload() => unawaited(_load());
    focusTimerChanges.addListener(reload);
    ref.onDispose(() => focusTimerChanges.removeListener(reload));
    unawaited(_load());
    return null;
  }

  Future<void> _load() async {
    try {
      state = await readFocusTimerState();
      await reconcile();
    } catch (error) {
      debugPrint('Focus timer load failed: $error');
    }
  }

  DateTime _now() => DateTime.now();

  Future<void> _render(
    FocusTimerState? next, {
    FocusTimerLabels? labels,
  }) async {
    try {
      final service = ref.read(reminderNotificationServiceProvider);
      await service.initialize();
      await renderFocusTimerNotifications(
        plugin: service.plugin,
        state: next,
        now: _now(),
        exactAllowed: await service.checkExactAlarmPermission(),
        labels: labels,
        schedule: service.schedulePluginNotification,
      );
    } catch (error) {
      debugPrint('Focus timer notification failed: $error');
    }
  }

  Future<void> _set(FocusTimerState? next, {FocusTimerLabels? labels}) async {
    state = next;
    await writeFocusTimerState(next);
    await _render(next, labels: labels);
  }

  /// Starts a timer; a running one is saved first.
  Future<void> start({
    required FocusMode mode,
    FocusLink link = const FocusLink(),
    int? minutes,
    DateTime? blockEnd,
    PomodoroConfig pomodoro = const PomodoroConfig(),
  }) async {
    if (state != null) await stop();
    await ref
        .read(reminderNotificationServiceProvider)
        .requestNotificationPermission();
    final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
    final labels = focusTimerLabels(l10n);
    await writeFocusTimerLabels(labels);
    await _saveFocusChoice(
      FocusChoice(
        mode: mode == FocusMode.block ? FocusMode.pomodoro : mode,
        minutes: minutes ?? 25,
        pomodoro: pomodoro,
      ),
    );
    final next = FocusTimerState.start(
      id: const Uuid().v4(),
      mode: mode,
      now: _now(),
      link: link,
      plannedMinutes: mode == FocusMode.countdown ? minutes : null,
      endAt: mode == FocusMode.block ? blockEnd : null,
      pomodoro: pomodoro,
    );
    await _set(next, labels: labels);
  }

  Future<void> pause() async {
    final current = state;
    if (current == null) return;
    await _set(current.pause(_now()));
  }

  Future<void> resume() async {
    final current = state;
    if (current == null) return;
    await _set(current.resume(_now()));
  }

  /// Ends the timer and saves the session (unless shorter than a minute or
  /// [discard]). Returns the saved focus seconds, or null.
  Future<int?> stop({bool discard = false}) async {
    final current = state;
    if (current == null) return null;
    final stopped = current.stop(_now());
    final seconds = discard ? null : await _save(stopped);
    await _set(null);
    return seconds;
  }

  /// Saves a timer that finished or was stopped from the notification.
  Future<void> reconcile() async {
    final current = state;
    if (current == null || _saving) return;
    final now = _now();
    if (!current.isFinished(now)) return;
    final end = current.stoppedAt ?? _finishTime(current, now);
    await _save(current.stop(end));
    await _set(null);
  }

  /// When a finished timer ran out (not when the app noticed it).
  DateTime _finishTime(FocusTimerState s, DateTime now) {
    if (s.mode == FocusMode.block && s.endAt != null) return s.endAt!;
    final total = s.totalSeconds ?? focusMaxSeconds;
    final elapsed = s.runningSeconds(now);
    return now.subtract(Duration(seconds: elapsed - total));
  }

  Future<int?> _save(FocusTimerState stopped) async {
    final end = stopped.stoppedAt!;
    final seconds = stopped.focusSeconds(end);
    if (seconds < focusMinimumSeconds) return null;
    _saving = true;
    try {
      await ref
          .read(goalsRepositoryProvider)
          .saveSession(
            id: null,
            day: focusSessionDay(stopped.startedAt),
            mode: stopped.mode.wire,
            source: 'timer',
            startedAt: stopped.startedAt,
            endedAt: end,
            plannedMinutes: stopped.sessionPlannedMinutes,
            focusSeconds: seconds,
            category: stopped.link.category,
            goalId: stopped.link.goalId,
            taskId: stopped.link.taskId,
            timeKey: stopped.link.timeKey,
            interruptions: stopped.interruptions,
          );
      return seconds;
    } finally {
      _saving = false;
    }
  }
}

/// Live focus sessions (newest first).
final focusSessionsProvider = StreamProvider<List<FocusSession>>((ref) {
  return ref.watch(goalsRepositoryProvider).watchSessions();
});

/// Focused seconds per day (all sessions).
final focusSecondsByDayProvider = Provider<Map<DateTime, int>>((ref) {
  final sessions = ref.watch(focusSessionsProvider).value ?? const [];
  final map = <DateTime, int>{};
  for (final s in sessions) {
    map[s.day] = (map[s.day] ?? 0) + s.focusSeconds;
  }
  return map;
});

/// Set when a notification tap asks for the timer; the routine page opens
/// it and clears this.
final focusTimerOpenPendingProvider =
    NotifierProvider<FocusTimerOpenPending, bool>(FocusTimerOpenPending.new);

class FocusTimerOpenPending extends Notifier<bool> {
  @override
  bool build() => false;

  void request() => state = true;

  void clear() => state = false;
}
