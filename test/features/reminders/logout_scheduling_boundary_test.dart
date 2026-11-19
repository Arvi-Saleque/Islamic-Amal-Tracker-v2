import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'logout waits for submitted plugin work and rejects later schedules',
    () async {
      final service = ReminderNotificationService();
      final scheduled = Completer<void>();
      final started = Completer<void>();
      var calls = 0;
      final inFlight = service.schedulePluginNotification(() {
        calls++;
        started.complete();
        return scheduled.future;
      });
      await started.future;

      var drained = false;
      final pause = service.pauseSchedulingForSignOut().then(
        (_) => drained = true,
      );
      await service.schedulePluginNotification(() async => calls++);
      expect(calls, 1);
      expect(drained, isFalse);

      scheduled.complete();
      await inFlight;
      await pause;
      expect(drained, isTrue);

      await service.resumeSchedulingAfterSignOutAttempt();
      await service.schedulePluginNotification(() async => calls++);
      expect(calls, 2);
    },
  );

  test('a new service instance honors the durable logout fence', () async {
    final first = ReminderNotificationService(persistScheduleFence: true);
    await first.pauseSchedulingForSignOut();
    final restarted = ReminderNotificationService(persistScheduleFence: true);
    var scheduled = false;
    await restarted.schedulePluginNotification(() async => scheduled = true);
    expect(scheduled, isFalse);

    await restarted.resumeSchedulingAfterSignOutAttempt();
    await restarted.schedulePluginNotification(() async => scheduled = true);
    expect(scheduled, isTrue);
  });
}
