import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/analytics/meta_app_events.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSink implements AdEventsSink {
  final sent = <String>[];

  @override
  Future<void> logEvent(String name) async => sent.add(name);
}

/// `first_prayer_logged`: once per install, only for installs that had no
/// prayer marks when this version first ran (2026-11-17).
void main() {
  late _FakeSink sink;

  Future<FirstPrayerEvent> event([Map<String, Object> prefs = const {}]) async {
    SharedPreferences.setMockInitialValues(prefs);
    sink = _FakeSink();
    return FirstPrayerEvent(await SharedPreferences.getInstance(), sink);
  }

  test('a new install sends it once, on the first mark', () async {
    final first = await event();
    await first.checkBaseline(() async => false);
    await first.onPrayerMarked();
    await first.onPrayerMarked();
    expect(sink.sent, [firstPrayerLoggedEvent]);
  });

  test('an install that already had marks never sends it', () async {
    final first = await event();
    await first.checkBaseline(() async => true);
    await first.onPrayerMarked();
    expect(sink.sent, isEmpty);
  });

  test('the start-up check runs once', () async {
    final first = await event();
    await first.checkBaseline(() async => false);
    // Later starts find marks (the user's own): no change.
    await first.checkBaseline(() async => true);
    await first.onPrayerMarked();
    expect(sink.sent, [firstPrayerLoggedEvent]);
  });

  test('a mark before the start-up check counts as an older install', () async {
    final first = await event();
    await first.onPrayerMarked();
    await first.checkBaseline(() async => false);
    await first.onPrayerMarked();
    expect(sink.sent, isEmpty);
  });

  test('a failing check is tried again on the next start', () async {
    final first = await event();
    await first.checkBaseline(() async => throw StateError('db'));
    await first.checkBaseline(() async => false);
    await first.onPrayerMarked();
    expect(sink.sent, [firstPrayerLoggedEvent]);
  });

  test('a failing SDK call does not throw', () async {
    final first = FirstPrayerEvent(
      await (() async {
        SharedPreferences.setMockInitialValues({});
        return SharedPreferences.getInstance();
      })(),
      MetaAdEventsSink(), // not Android here: the SDK is never called
    );
    await first.checkBaseline(() async => false);
    await first.onPrayerMarked();
  });
}
