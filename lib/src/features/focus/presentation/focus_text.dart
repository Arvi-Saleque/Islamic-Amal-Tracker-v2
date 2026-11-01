import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import '../domain/focus_timer.dart';

String focusDigits(AppLocalizations l10n, Object value) =>
    AppTimeFormatter.localizeDigits('$value', l10n.localeName);

/// "1 h 20 min" style, from seconds (at least a minute is shown).
String focusDuration(AppLocalizations l10n, int seconds) =>
    plannerDuration(l10n, (seconds / 60).round().clamp(1, 100000));

/// "12:05" or "1:02:05" with the app's digits.
String focusClock(AppLocalizations l10n, int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  final text = h > 0 ? '$h:${two(m)}:${two(sec)}' : '${two(m)}:${two(sec)}';
  return focusDigits(l10n, text);
}

String focusModeName(AppLocalizations l10n, FocusMode mode) => switch (mode) {
  FocusMode.pomodoro => l10n.focusModePomodoro,
  FocusMode.countdown => l10n.focusModeCountdown,
  FocusMode.stopwatch => l10n.focusModeStopwatch,
  FocusMode.block => l10n.focusModeBlock,
};

String focusModeWireName(AppLocalizations l10n, String wire) {
  final mode = FocusMode.fromWire(wire);
  return mode == null ? l10n.focusSourceManual : focusModeName(l10n, mode);
}

String focusPhaseName(AppLocalizations l10n, FocusPhaseKind kind) =>
    switch (kind) {
      FocusPhaseKind.work => l10n.focusPhaseWork,
      FocusPhaseKind.shortBreak => l10n.focusPhaseShortBreak,
      FocusPhaseKind.longBreak => l10n.focusPhaseLongBreak,
    };
