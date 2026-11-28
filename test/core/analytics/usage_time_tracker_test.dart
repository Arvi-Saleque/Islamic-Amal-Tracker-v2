import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/analytics/usage_time_tracker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Time in the app, per day, for the daily report (usage_time_tracker.dart).
void main() {
  late SharedPreferences prefs;
  late DateTime clock;
  late UsageTimeTracker tracker;
  final day = DateTime(2026, 11, 28);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    clock = DateTime(2026, 11, 28, 9);
    tracker = UsageTimeTracker(prefs: prefs, now: () => clock);
  });

  void wait(Duration duration) => clock = clock.add(duration);

  test('counts opens and the time in front, not in the background', () {
    tracker.start();
    wait(const Duration(minutes: 5));
    tracker.paused();
    wait(const Duration(hours: 2));
    tracker.resumed();
    wait(const Duration(minutes: 3));
    tracker.paused();

    final usage = tracker.usageFor(day)!;
    expect(usage['opens'], 2);
    expect(usage['seconds'], 8 * 60);
  });

  test('a quick switch away and back is the same open', () {
    tracker.start();
    wait(const Duration(minutes: 1));
    tracker.paused();
    wait(const Duration(seconds: 10));
    tracker.resumed();
    wait(const Duration(minutes: 1));
    tracker.paused();

    expect(tracker.usageFor(day)!['opens'], 1);
    expect(tracker.usageFor(day)!['seconds'], 120);
  });

  test('time on each page', () {
    tracker.start();
    tracker.pageChanged('today');
    wait(const Duration(seconds: 40));
    tracker.pageChanged('prayer');
    wait(const Duration(seconds: 90));
    tracker.paused();
    wait(const Duration(minutes: 10));
    tracker.resumed();
    wait(const Duration(seconds: 20));
    tracker.pageChanged('dua');
    wait(const Duration(seconds: 5));
    tracker.paused();

    expect(tracker.usageFor(day)!['screens'], {
      'today': 40,
      'prayer': 110,
      'dua': 5,
    });
  });

  test('a dua read is timed only while the app is in front, capped', () {
    tracker.start();
    final first = tracker.duaOpened('dua_rabbana_atina', 'Rabbana atina');
    wait(const Duration(seconds: 45));
    tracker.paused();
    wait(const Duration(hours: 1));
    tracker.resumed();
    wait(const Duration(seconds: 15));
    tracker.duaClosed(first);

    final tap = tracker.duaOpened('dua_rabbana_atina', 'Rabbana atina');
    wait(const Duration(seconds: 1));
    tracker.duaClosed(tap);

    final long = tracker.duaOpened('dua_long', 'Long');
    wait(const Duration(hours: 2));
    tracker.duaClosed(long);

    final duas = tracker.usageFor(day)!['duas']! as Map;
    expect(duas['dua_rabbana_atina'], {'t': 'Rabbana atina', 's': 60, 'n': 1});
    expect(duas['dua_long'], {
      't': 'Long',
      's': UsageTimeTracker.maxDua.inSeconds,
      'n': 1,
    });
  });

  test('nothing kept is null, and a sent day is forgotten', () async {
    expect(tracker.usageFor(day), isNull);
    tracker.start();
    wait(const Duration(minutes: 1));
    tracker.paused();
    expect(tracker.usageFor(day), isNotNull);
    await tracker.forget(day);
    expect(tracker.usageFor(day), isNull);
  });

  test('a slice left open for hours counts at most maxSlice', () {
    tracker.start();
    wait(const Duration(hours: 10));
    tracker.paused();
    expect(
      tracker.usageFor(day)!['seconds'],
      UsageTimeTracker.maxSlice.inSeconds,
    );
  });

  test('old days are dropped at start', () async {
    await prefs.setString('${UsageTimeTracker.keyPrefix}2026-11-01', '{}');
    tracker.start();
    expect(prefs.getString('${UsageTimeTracker.keyPrefix}2026-11-01'), isNull);
  });
}
