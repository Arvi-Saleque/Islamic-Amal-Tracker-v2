import 'dart:convert';

import 'focus_lock.dart';
import 'salah_lock.dart';

/// Sleep lock (phase 5c): from a set time at night until Fajr (or a set
/// time in the morning) the chosen apps are covered by a lock screen.

class SleepLockSettings {
  const SleepLockSettings({
    this.on = false,
    this.start = 23 * 60,
    this.endAtFajr = true,
    this.end = 6 * 60,
    this.difficulty = StrictDifficulty.medium,
    this.dnd = true,
  });

  final bool on;

  /// Start, minutes after midnight. Before noon means after midnight (the
  /// night of the day before).
  final int start;

  /// Ends at the Fajr start (follows the prayer times every day).
  final bool endAtFajr;

  /// The morning end when [endAtFajr] is off, minutes after midnight.
  final int end;
  final StrictDifficulty difficulty;

  /// Do Not Disturb during the lock (needs DND access).
  final bool dnd;

  SleepLockSettings copyWith({
    bool? on,
    int? start,
    bool? endAtFajr,
    int? end,
    StrictDifficulty? difficulty,
    bool? dnd,
  }) => SleepLockSettings(
    on: on ?? this.on,
    start: start ?? this.start,
    endAtFajr: endAtFajr ?? this.endAtFajr,
    end: end ?? this.end,
    difficulty: difficulty ?? this.difficulty,
    dnd: dnd ?? this.dnd,
  );

  String encode() => jsonEncode({
    'on': on,
    'start': start,
    'endAtFajr': endAtFajr,
    'end': end,
    'difficulty': difficulty.value,
    'dnd': dnd,
  });

  static SleepLockSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return const SleepLockSettings();
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return const SleepLockSettings();
      int minute(String key, int fallback) {
        final v = json[key];
        return v is int && v >= 0 && v < 24 * 60 ? v : fallback;
      }

      return SleepLockSettings(
        on: json['on'] == true,
        start: minute('start', 23 * 60),
        endAtFajr: json['endAtFajr'] != false,
        end: minute('end', 6 * 60),
        difficulty: StrictDifficulty.fromValue(json['difficulty']),
        dnd: json['dnd'] != false,
      );
    } catch (_) {
      return const SleepLockSettings();
    }
  }
}

const sleepLockSettingKey = 'sleep_lock';

/// Longest a night can lock (a far-off Fajr or a wrong time).
const sleepLockMaxHours = 16;

/// The window of the night that starts on the evening of [night].
FocusLockWindow? sleepLockWindowOf({
  required SleepLockSettings settings,
  required DateTime night,
  required Map<DateTime, DateTime> fajr,
  required String title,
}) {
  final evening = DateTime(night.year, night.month, night.day);
  final startDay = settings.start >= 12 * 60
      ? evening
      : DateTime(evening.year, evening.month, evening.day + 1);
  final start = startDay.add(Duration(minutes: settings.start));
  DateTime? end;
  if (settings.endAtFajr) {
    for (final d in [
      startDay,
      DateTime(startDay.year, startDay.month, startDay.day + 1),
    ]) {
      final f = fajr[d];
      if (f != null && f.isAfter(start)) {
        end = f;
        break;
      }
    }
  }
  if (end == null) {
    var fixed = startDay.add(Duration(minutes: settings.end));
    if (!fixed.isAfter(start)) {
      fixed = DateTime(
        startDay.year,
        startDay.month,
        startDay.day + 1,
      ).add(Duration(minutes: settings.end));
    }
    end = fixed;
  }
  if (end.difference(start) > const Duration(hours: sleepLockMaxHours)) {
    end = start.add(const Duration(hours: sleepLockMaxHours));
  }
  return FocusLockWindow(
    id: 'sleep@${strictDayKey(evening)}',
    title: title,
    day: evening,
    start: start,
    end: end,
  );
}

/// The windows of [nights] that are not over at [now]. [fajr] holds each
/// calendar day's Fajr start (missing days use the fixed end).
List<FocusLockWindow> sleepLockWindows({
  required SleepLockSettings settings,
  required List<DateTime> nights,
  required Map<DateTime, DateTime> fajr,
  required DateTime now,
  required String title,
}) {
  if (!settings.on) return const [];
  final windows = <FocusLockWindow>[];
  for (final night in nights) {
    final w = sleepLockWindowOf(
      settings: settings,
      night: night,
      fajr: fajr,
      title: title,
    );
    if (w != null && w.end.isAfter(now)) windows.add(w);
  }
  return windows..sort((a, b) => a.start.compareTo(b.start));
}
