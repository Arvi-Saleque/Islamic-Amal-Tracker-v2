import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/reminders_providers.dart';

/// Reminders are absolute instants, so after a device timezone change every
/// reminder is scheduled again, once per change.
void main() {
  late List<String?> zones;
  late List<String> changes;
  String? stored;

  DeviceTimeZoneChangeWatcher watcher({bool persist = false}) =>
      DeviceTimeZoneChangeWatcher(
        readCurrentZone: () async => zones.removeAt(0),
        onZoneChanged: (zone) async => changes.add(zone),
        readLastKnown: persist ? () async => stored : null,
        writeLastKnown: persist ? (zone) async => stored = zone : null,
      );

  setUp(() {
    changes = [];
    stored = null;
  });

  test('the first check only records the zone', () async {
    zones = ['Asia/Dhaka'];
    expect(await watcher().check(), isFalse);
    expect(changes, isEmpty);
  });

  test('a change reschedules once', () async {
    zones = ['Asia/Dhaka', 'Asia/Riyadh', 'Asia/Riyadh'];
    final w = watcher();
    await w.check();
    expect(await w.check(), isTrue);
    expect(await w.check(), isFalse);
    expect(changes, ['Asia/Riyadh']);
  });

  test('an unreadable zone is ignored', () async {
    zones = ['Asia/Dhaka', null, 'Asia/Dhaka'];
    final w = watcher();
    for (var i = 0; i < 3; i++) {
      await w.check();
    }
    expect(changes, isEmpty);
  });

  test(
    'a change while the app was closed is noticed on the next start',
    () async {
      zones = ['Asia/Dhaka'];
      await watcher(persist: true).check();
      expect(stored, 'Asia/Dhaka');

      zones = ['Europe/London'];
      expect(await watcher(persist: true).check(), isTrue);
      expect(changes, ['Europe/London']);
      expect(stored, 'Europe/London');
    },
  );
}
