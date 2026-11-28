import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// How long the app is used, kept per day on this phone and sent with the
/// daily report (2.3.4, user's decision 2026-11-28): how many times it was
/// opened, how long it was in front, how long each page was open and how
/// long each dua was read. Nothing personal: the report goes out under the
/// install's random id like the rest (usage_report.dart).
///
/// Time only runs while the app is in front. A slice is capped
/// ([maxSlice], [maxDua]) so a phone left open on a page does not count
/// hours; a dua open for less than [minDua] is a tap, not a read.
class UsageTimeTracker {
  UsageTimeTracker({required this.prefs, required this.now});

  static const keyPrefix = 'usage.time.';

  /// Coming back after this long counts as a new open.
  static const newOpenAfter = Duration(seconds: 30);
  static const maxSlice = Duration(hours: 3);
  static const maxDua = Duration(minutes: 30);
  static const minDua = Duration(seconds: 2);

  /// Days kept on the phone at most (the report goes a week back).
  static const keepDays = 9;

  /// Duas sent per day at most (the most read ones), to keep the report small.
  static const maxDuas = 40;
  static const maxTitle = 60;

  final SharedPreferences prefs;
  final DateTime Function() now;

  bool _started = false;
  DateTime? _foregroundSince;
  DateTime? _backgroundSince;
  String? _page;
  DateTime? _pageSince;
  final Map<int, _DuaRead> _duas = {};
  int _nextHandle = 0;

  /// The app just started (in front).
  void start() {
    if (_started) return;
    _started = true;
    final at = now();
    _foregroundSince = at;
    _pageSince = at;
    _update(at, (day) => day['opens'] = _int(day['opens']) + 1);
    _forgetOld(at);
  }

  /// The app came back to the front.
  void resumed() {
    if (!_started) {
      start();
      return;
    }
    if (_foregroundSince != null) return;
    final at = now();
    final away = _backgroundSince == null
        ? null
        : at.difference(_backgroundSince!);
    if (away == null || away >= newOpenAfter) {
      _update(at, (day) => day['opens'] = _int(day['opens']) + 1);
    }
    _foregroundSince = at;
    _backgroundSince = null;
    _pageSince = at;
    for (final read in _duas.values) {
      read.since = at;
    }
  }

  /// The app went to the background (or is closing).
  void paused() {
    final since = _foregroundSince;
    if (since == null) return;
    final at = now();
    final seconds = _seconds(since, at, maxSlice);
    if (seconds > 0) {
      _update(since, (day) => day['seconds'] = _int(day['seconds']) + seconds);
    }
    _flushPage(at);
    for (final read in _duas.values) {
      read.stop(at);
    }
    _foregroundSince = null;
    _backgroundSince = at;
    _pageSince = null;
  }

  /// A page of the app is now shown (its route name, e.g. "prayer").
  void pageChanged(String page) {
    if (page == _page) return;
    final at = now();
    _flushPage(at);
    _page = page;
    _pageSince = _foregroundSince == null ? null : at;
  }

  /// A dua was opened; give the handle back to [duaClosed].
  int duaOpened(String id, String title) {
    final handle = _nextHandle++;
    final at = now();
    _duas[handle] = _DuaRead(
      id: id,
      title: title,
      openedAt: at,
      since: _foregroundSince == null ? null : at,
    );
    return handle;
  }

  void duaClosed(int handle) {
    final read = _duas.remove(handle);
    if (read == null) return;
    read.stop(now());
    if (read.seconds < minDua.inSeconds) return;
    final seconds = read.seconds > maxDua.inSeconds
        ? maxDua.inSeconds
        : read.seconds;
    _update(read.openedAt, (day) {
      final duas = _map(day['duas']);
      final entry = _map(duas[read.id]);
      entry['t'] = _short(read.title);
      entry['s'] = _int(entry['s']) + seconds;
      entry['n'] = _int(entry['n']) + 1;
      duas[read.id] = entry;
      day['duas'] = duas;
    });
  }

  /// What was kept for [day], ready to send; null when nothing.
  Map<String, Object?>? usageFor(DateTime day) {
    final raw = prefs.getString('$keyPrefix${_ymd(day)}');
    if (raw == null) return null;
    final Map<String, Object?> stored;
    try {
      stored = _map(jsonDecode(raw));
    } catch (_) {
      return null;
    }
    final opens = _int(stored['opens']);
    final seconds = _int(stored['seconds']);
    final screens = {
      for (final entry in _map(stored['screens']).entries)
        if (_int(entry.value) > 0) entry.key: _int(entry.value),
    };
    int secondsOf(MapEntry<String, Object?> entry) =>
        _int(_map(entry.value)['s']);
    final duaEntries = _map(stored['duas']).entries.toList()
      ..sort((a, b) => secondsOf(b).compareTo(secondsOf(a)));
    final duas = {
      for (final entry in duaEntries.take(maxDuas))
        entry.key: {
          't': _short('${_map(entry.value)['t'] ?? ''}'),
          's': _int(_map(entry.value)['s']),
          'n': _int(_map(entry.value)['n']),
        },
    };
    if (opens == 0 && seconds == 0 && screens.isEmpty && duas.isEmpty) {
      return null;
    }
    return {
      'opens': opens,
      'seconds': seconds,
      'screens': screens,
      'duas': duas,
    };
  }

  /// [day] was sent: it is not kept any more.
  Future<void> forget(DateTime day) => prefs.remove('$keyPrefix${_ymd(day)}');

  void _flushPage(DateTime at) {
    final page = _page;
    final since = _pageSince;
    if (page == null || since == null) return;
    final seconds = _seconds(since, at, maxSlice);
    if (seconds > 0) {
      _update(since, (day) {
        final screens = _map(day['screens']);
        screens[page] = _int(screens[page]) + seconds;
        day['screens'] = screens;
      });
    }
    _pageSince = at;
  }

  void _update(DateTime at, void Function(Map<String, Object?> day) change) {
    final key = '$keyPrefix${_ymd(at)}';
    Map<String, Object?> day;
    try {
      day = _map(jsonDecode(prefs.getString(key) ?? '{}'));
    } catch (_) {
      day = {};
    }
    change(day);
    unawaited(prefs.setString(key, jsonEncode(day)));
  }

  void _forgetOld(DateTime at) {
    final oldest = DateTime(at.year, at.month, at.day - keepDays);
    for (final key in prefs.getKeys().where((k) => k.startsWith(keyPrefix))) {
      final day = DateTime.tryParse(key.substring(keyPrefix.length));
      if (day == null || day.isBefore(oldest)) unawaited(prefs.remove(key));
    }
  }
}

class _DuaRead {
  _DuaRead({
    required this.id,
    required this.title,
    required this.openedAt,
    required this.since,
  });

  final String id;
  final String title;
  final DateTime openedAt;
  DateTime? since;
  int seconds = 0;

  void stop(DateTime at) {
    final from = since;
    if (from == null) return;
    seconds += _seconds(from, at, UsageTimeTracker.maxDua);
    since = null;
  }
}

int _seconds(DateTime from, DateTime to, Duration cap) {
  final seconds = to.difference(from).inSeconds;
  if (seconds <= 0) return 0;
  return seconds > cap.inSeconds ? cap.inSeconds : seconds;
}

int _int(Object? value) => value is num ? value.toInt() : 0;

Map<String, Object?> _map(Object? value) =>
    value is Map ? Map<String, Object?>.from(value) : <String, Object?>{};

String _short(String text) => text.length > UsageTimeTracker.maxTitle
    ? text.substring(0, UsageTimeTracker.maxTitle)
    : text;

String _ymd(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
