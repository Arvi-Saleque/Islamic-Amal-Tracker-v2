import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Plugin settings shared by the app and the background isolates.
///
/// iOS refuses to initialize without its own settings. The permission is
/// not asked here: `ReminderNotificationService.requestNotificationPermission`
/// asks when the user turns on something that needs it.
const notificationInitializationSettings = InitializationSettings(
  android: AndroidInitializationSettings('ic_stat_notification'),
  iOS: DarwinInitializationSettings(
    requestAlertPermission: false,
    requestBadgePermission: false,
    requestSoundPermission: false,
  ),
);
