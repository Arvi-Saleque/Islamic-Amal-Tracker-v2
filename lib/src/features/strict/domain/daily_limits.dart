import 'dart:convert';

import 'focus_lock.dart';

/// Daily limits (phase 5c-2): minutes per app and an optional total for
/// the time-wasting apps. A warning comes 5 minutes before the end; a used
/// up limit locks the app until midnight.

const dailyLimitMinMinutes = 5;
const dailyLimitMaxMinutes = 600;
const dailyLimitStep = 5;
const dailyLimitDefaultMinutes = 30;
const dailyLimitWarnMinutes = 5;

int _clampMinutes(int minutes) =>
    minutes.clamp(dailyLimitMinMinutes, dailyLimitMaxMinutes);

class DailyLimitSettings {
  const DailyLimitSettings({
    this.on = false,
    this.apps = const {},
    this.total,
    this.difficulty = StrictDifficulty.medium,
  });

  final bool on;

  /// Minutes per package.
  final Map<String, int> apps;

  /// Minutes for all time-wasting apps together; null when not set.
  final int? total;
  final StrictDifficulty difficulty;

  bool get hasLimits => apps.isNotEmpty || total != null;

  DailyLimitSettings copyWith({
    bool? on,
    Map<String, int>? apps,
    StrictDifficulty? difficulty,
  }) => DailyLimitSettings(
    on: on ?? this.on,
    apps: apps ?? this.apps,
    total: total,
    difficulty: difficulty ?? this.difficulty,
  );

  /// Sets [pkg]'s limit; null removes it.
  DailyLimitSettings withApp(String pkg, int? minutes) => copyWith(
    apps: minutes == null
        ? ({...apps}..remove(pkg))
        : {...apps, pkg: _clampMinutes(minutes)},
  );

  /// Sets the total; null removes it.
  DailyLimitSettings withTotal(int? minutes) => DailyLimitSettings(
    on: on,
    apps: apps,
    total: minutes == null ? null : _clampMinutes(minutes),
    difficulty: difficulty,
  );

  String encode() => jsonEncode({
    'on': on,
    'apps': apps,
    'total': ?total,
    'difficulty': difficulty.value,
  });

  static DailyLimitSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return const DailyLimitSettings();
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return const DailyLimitSettings();
      final apps = json['apps'];
      final total = json['total'];
      return DailyLimitSettings(
        on: json['on'] == true,
        apps: {
          if (apps is Map)
            for (final e in apps.entries)
              if (e.key is String &&
                  e.value is int &&
                  (e.key as String).isNotEmpty)
                e.key as String: _clampMinutes(e.value as int),
        },
        total: total is int ? _clampMinutes(total) : null,
        difficulty: StrictDifficulty.fromValue(json['difficulty']),
      );
    } catch (_) {
      return const DailyLimitSettings();
    }
  }
}

const dailyLimitSettingKey = 'daily_limits';

/// Minutes left of [limit] after [usedMs], never below 0.
int dailyLimitMinutesLeft(int limit, int usedMs) {
  final left = limit * 60000 - usedMs;
  return left <= 0 ? 0 : (left + 59999) ~/ 60000;
}
