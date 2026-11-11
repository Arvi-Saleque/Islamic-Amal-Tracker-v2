import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/core/platform/app_platform.dart';
import '../../../src/features/reminders/data/dhikr_interval_ios_notifications.dart';
import '../../../src/features/reminders/data/reminder_notification_service.dart';

abstract interface class LogoutReminderCleanup {
  Future<void> cancelForSignOut();
  Future<void> resumeForAuthenticatedUser();
}

final logoutReminderCleanupProvider = Provider<LogoutReminderCleanup>((ref) {
  return PlatformLogoutReminderCleanup(
    ref.watch(reminderNotificationServiceProvider),
  );
});

/// Every app notification and native alarm belongs to the current device
/// profile. The native call only touches this app's reminder alarm store; it
/// does not cancel widget refreshes or alarms owned by other applications.
class PlatformLogoutReminderCleanup implements LogoutReminderCleanup {
  const PlatformLogoutReminderCleanup(this._service);

  final ReminderNotificationService _service;
  static const _channel = MethodChannel('iam/native_alarm');

  @override
  Future<void> cancelForSignOut() async {
    await _service.pauseSchedulingForSignOut();
    await _service.initialize();
    await _service.plugin.cancelAll();
    // The native alarm store exists on Android only; iOS has nothing but
    // the plugin notifications cancelled above.
    if (hasAndroidNativeFeatures) {
      final cancelled = await _channel.invokeMethod<bool>(
        'cancelAllAccountAlarmsForSignOut',
      );
      if (cancelled != true) {
        throw StateError('Native reminder cancellation was incomplete.');
      }
    }
    await _service.clearPendingActionsForSignOut();
    // "Recited" taps not yet added to the tracker belong to this account.
    await clearDhikrIosPendingTaps();
    ReminderNotificationService.activeNativeAlarmIdNotifier.value = null;
    ReminderNotificationService.activeStrongAlarmSessionNotifier.value = null;
    ReminderNotificationService.activeStrongAlarmTriggerNotifier.value = null;
    ReminderNotificationService.activeStrongAlarmUiStateNotifier.value = null;
  }

  @override
  Future<void> resumeForAuthenticatedUser() async {
    if (hasAndroidNativeFeatures) {
      final resumed = await _channel.invokeMethod<bool>(
        'resumeAccountAlarmsForAuthenticatedUser',
      );
      if (resumed != true) {
        throw StateError('Native reminder scheduling could not resume.');
      }
    }
    await _service.resumeSchedulingAfterSignOutAttempt();
  }
}
