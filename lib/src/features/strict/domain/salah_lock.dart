import 'dart:convert';

import '../../screen_time/domain/screen_time_rules.dart';
import 'focus_lock.dart';

/// Salah lock (phase 5a): during a range around each prayer, the chosen
/// apps are covered by a lock screen. Pure rules: the settings, the
/// concrete windows of the coming days and the blocked package list.

const salahLockPrayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// What a prayer's range is measured from.
enum SalahLockAnchor {
  /// The prayer's start (adhan).
  start('start'),

  /// The jamaat time the user set (falls back to the start when none).
  jamaah('jamaah');

  const SalahLockAnchor(this.value);

  final String value;

  static SalahLockAnchor fromValue(Object? value) =>
      value == 'jamaah' ? SalahLockAnchor.jamaah : SalahLockAnchor.start;
}

/// One prayer's range: from anchor + [startOffset] minutes for [length]
/// minutes. [startOffset] may be negative (before the jamaat).
class SalahLockRule {
  const SalahLockRule({
    this.on = true,
    this.anchor = SalahLockAnchor.start,
    this.startOffset = 10,
    this.length = 30,
  });

  final bool on;
  final SalahLockAnchor anchor;
  final int startOffset;
  final int length;

  SalahLockRule copyWith({
    bool? on,
    SalahLockAnchor? anchor,
    int? startOffset,
    int? length,
  }) => SalahLockRule(
    on: on ?? this.on,
    anchor: anchor ?? this.anchor,
    startOffset: startOffset ?? this.startOffset,
    length: length ?? this.length,
  );

  Map<String, Object> toJson() => {
    'on': on,
    'anchor': anchor.value,
    'startOffset': startOffset,
    'length': length,
  };

  static SalahLockRule fromJson(Object? json) {
    if (json is! Map) return const SalahLockRule();
    int read(String key, int fallback, int min, int max) {
      final v = json[key];
      return v is int ? v.clamp(min, max) : fallback;
    }

    return SalahLockRule(
      on: json['on'] != false,
      anchor: SalahLockAnchor.fromValue(json['anchor']),
      startOffset: read('startOffset', 10, -60, 120),
      length: read('length', 30, 5, 180),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SalahLockRule &&
      other.on == on &&
      other.anchor == anchor &&
      other.startOffset == startOffset &&
      other.length == length;

  @override
  int get hashCode => Object.hash(on, anchor, startOffset, length);
}

/// The synced setting (key [salahLockSettingKey]). Off until the user turns
/// it on; a missing setting means these defaults.
class SalahLockSettings {
  const SalahLockSettings({
    this.on = false,
    this.rules = const {},
    this.pausedUntil,
    this.dnd = true,
    this.difficulty = StrictDifficulty.medium,
  });

  /// Medium (the 5a rule) or hard (the mentor's code, phase 6c-2).
  final StrictDifficulty difficulty;

  final bool on;
  final Map<String, SalahLockRule> rules;

  /// Do Not Disturb during the lock (phase 5c; needs DND access).
  final bool dnd;

  /// Paused through this day (`yyyy-mm-dd`, e.g. days of menses); null
  /// when not paused.
  final String? pausedUntil;

  SalahLockRule ruleOf(String prayer) => rules[prayer] ?? const SalahLockRule();

  /// Whether [day] is a paused day.
  bool isPausedOn(DateTime day) {
    final until = pausedUntil;
    return until != null && strictDayKey(day).compareTo(until) <= 0;
  }

  SalahLockSettings copyWith({
    bool? on,
    Map<String, SalahLockRule>? rules,
    bool? dnd,
    StrictDifficulty? difficulty,
  }) => SalahLockSettings(
    on: on ?? this.on,
    rules: rules ?? this.rules,
    pausedUntil: pausedUntil,
    dnd: dnd ?? this.dnd,
    difficulty: difficulty ?? this.difficulty,
  );

  /// Pauses through [day] (null: not paused).
  SalahLockSettings pausedThrough(DateTime? day) => SalahLockSettings(
    on: on,
    rules: rules,
    pausedUntil: day == null ? null : strictDayKey(day),
    dnd: dnd,
    difficulty: difficulty,
  );

  SalahLockSettings withRule(String prayer, SalahLockRule rule) =>
      copyWith(rules: {...rules, prayer: rule});

  String encode() => jsonEncode({
    'on': on,
    'rules': {for (final p in salahLockPrayers) p: ruleOf(p).toJson()},
    'pausedUntil': ?pausedUntil,
    'dnd': dnd,
    'difficulty': difficulty.value,
  });

  static SalahLockSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return const SalahLockSettings();
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return const SalahLockSettings();
      final rules = json['rules'] is Map ? json['rules'] as Map : const {};
      return SalahLockSettings(
        on: json['on'] == true,
        rules: {
          for (final p in salahLockPrayers)
            if (rules.containsKey(p)) p: SalahLockRule.fromJson(rules[p]),
        },
        pausedUntil: json['pausedUntil'] is String
            ? json['pausedUntil'] as String
            : null,
        dnd: json['dnd'] != false,
        // The salah lock has no soft level.
        difficulty: json['difficulty'] == 'hard'
            ? StrictDifficulty.hard
            : StrictDifficulty.medium,
      );
    } catch (_) {
      return const SalahLockSettings();
    }
  }
}

const salahLockSettingKey = 'salah_lock';

/// `yyyy-mm-dd` of [day].
String strictDayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// One concrete lock window.
class SalahLockWindow {
  const SalahLockWindow({
    required this.prayer,
    required this.day,
    required this.start,
    required this.end,
  });

  final String prayer;

  /// The prayer day.
  final DateTime day;
  final DateTime start;
  final DateTime end;

  String get dayKey =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  String get id => '$prayer@$dayKey';

  Map<String, Object> toJson() => {
    'id': id,
    'prayer': prayer,
    'day': dayKey,
    'startMs': start.millisecondsSinceEpoch,
    'endMs': end.millisecondsSinceEpoch,
  };
}

/// The windows of [days]: each prayer that is on and not marked yet
/// ([marked] holds `yyyy-mm-dd|prayer`), from its anchor + offset for its
/// length, and not already over at [now]. [starts] / [jamaah] give each
/// day's prayer start and jamaat instants (jamaat may be missing).
List<SalahLockWindow> salahLockWindows({
  required SalahLockSettings settings,
  required List<DateTime> days,
  required Map<DateTime, Map<String, DateTime>> starts,
  required Map<DateTime, Map<String, DateTime>> jamaah,
  required Set<String> marked,
  required DateTime now,
}) {
  if (!settings.on) return const [];
  final windows = <SalahLockWindow>[];
  for (final d in days) {
    final day = DateTime(d.year, d.month, d.day);
    if (settings.isPausedOn(day)) continue;
    for (final prayer in salahLockPrayers) {
      final rule = settings.ruleOf(prayer);
      if (!rule.on) continue;
      final start = starts[day]?[prayer];
      if (start == null) continue;
      final anchor = rule.anchor == SalahLockAnchor.jamaah
          ? (jamaah[day]?[prayer] ?? start)
          : start;
      final window = SalahLockWindow(
        prayer: prayer,
        day: day,
        start: anchor.add(Duration(minutes: rule.startOffset)),
        end: anchor.add(Duration(minutes: rule.startOffset + rule.length)),
      );
      if (marked.contains('${window.dayKey}|$prayer')) continue;
      if (!window.end.isAfter(now)) continue;
      windows.add(window);
    }
  }
  windows.sort((a, b) => a.start.compareTo(b.start));
  return windows;
}

/// The packages a lock covers: time-wasting apps (as the screen time
/// kinds say, with the user's changes there), plus apps the user added,
/// minus apps the user took out. Used by the salah and the focus lock.
Set<String> salahLockBlocked({
  required Iterable<AppUsage> apps,
  required Map<String, AppKind> kinds,
  required Set<String> added,
  required Set<String> removed,
}) => {
  for (final app in apps)
    if (kindOf(app, kinds) == AppKind.waste) app.packageName,
  ...added,
}..removeAll(removed);
