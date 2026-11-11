import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/database_enums.dart';
import '../../focus/data/focus_timer_notifications.dart';
import 'routine_nudge_notifications.dart';

/// iOS shows a notification's buttons from a category registered when the
/// plugin starts, not from the notification itself (as Android does).
const darwinCategoryRoutineNudge = 'iam_routine_nudge';
const darwinCategoryFocusRunning = 'iam_focus_running';
const darwinCategoryFocusPaused = 'iam_focus_paused';

/// Notification sounds on iOS. The files are copied from the Flutter assets
/// into the app's Library/Sounds folder, where iOS looks for them.
/// 28 seconds (iOS plays at most 30): the short alarm sound, repeated.
const darwinSoundAlarm = 'alarm_long.wav';
const darwinSoundGentle = 'gentle_beep_once.wav';

const _actionLabelsKey = 'notification_action_labels';

/// The button texts of the iOS categories, in the app's language.
class NotificationActionLabels {
  const NotificationActionLabels({
    required this.nudgeSnooze,
    required this.nudgeSkip,
    required this.focusPause,
    required this.focusResume,
    required this.focusStop,
  });

  /// Used until the app has stored its own (and on Android, which takes
  /// the texts from each notification).
  static const fallback = NotificationActionLabels(
    nudgeSnooze: 'In 10 minutes',
    nudgeSkip: 'Skip today',
    focusPause: 'Pause',
    focusResume: 'Resume',
    focusStop: 'Finish',
  );

  final String nudgeSnooze;
  final String nudgeSkip;
  final String focusPause;
  final String focusResume;
  final String focusStop;

  Map<String, String> toJson() => {
    'nudgeSnooze': nudgeSnooze,
    'nudgeSkip': nudgeSkip,
    'focusPause': focusPause,
    'focusResume': focusResume,
    'focusStop': focusStop,
  };

  static NotificationActionLabels fromJson(Object? json) {
    if (json is! Map) return fallback;
    String read(String key, String otherwise) {
      final value = json[key];
      return value is String && value.trim().isNotEmpty ? value : otherwise;
    }

    return NotificationActionLabels(
      nudgeSnooze: read('nudgeSnooze', fallback.nudgeSnooze),
      nudgeSkip: read('nudgeSkip', fallback.nudgeSkip),
      focusPause: read('focusPause', fallback.focusPause),
      focusResume: read('focusResume', fallback.focusResume),
      focusStop: read('focusStop', fallback.focusStop),
    );
  }
}

/// Kept for the background isolates: they start the plugin too, and iOS
/// replaces the registered categories on every start.
Future<void> writeNotificationActionLabels(
  NotificationActionLabels labels,
) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_actionLabelsKey, jsonEncode(labels.toJson()));
}

Future<NotificationActionLabels> readNotificationActionLabels() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_actionLabelsKey);
    if (raw == null) return NotificationActionLabels.fallback;
    return NotificationActionLabels.fromJson(jsonDecode(raw));
  } catch (_) {
    return NotificationActionLabels.fallback;
  }
}

/// Plugin settings shared by the app and the background isolates.
///
/// iOS refuses to start without its own settings. The permission is not
/// asked here: `ReminderNotificationService.requestNotificationPermission`
/// asks when the user turns on something that needs it.
InitializationSettings notificationInitializationSettings([
  NotificationActionLabels labels = NotificationActionLabels.fallback,
]) => InitializationSettings(
  android: const AndroidInitializationSettings('ic_stat_notification'),
  iOS: DarwinInitializationSettings(
    requestAlertPermission: false,
    requestBadgePermission: false,
    requestSoundPermission: false,
    notificationCategories: [
      DarwinNotificationCategory(
        darwinCategoryRoutineNudge,
        actions: [
          DarwinNotificationAction.plain(
            routineNudgeSnoozeAction,
            labels.nudgeSnooze,
          ),
          DarwinNotificationAction.plain(
            routineNudgeSkipAction,
            labels.nudgeSkip,
          ),
        ],
      ),
      DarwinNotificationCategory(
        darwinCategoryFocusRunning,
        actions: [
          DarwinNotificationAction.plain(focusPauseAction, labels.focusPause),
          DarwinNotificationAction.plain(focusStopAction, labels.focusStop),
        ],
      ),
      DarwinNotificationCategory(
        darwinCategoryFocusPaused,
        actions: [
          DarwinNotificationAction.plain(focusResumeAction, labels.focusResume),
          DarwinNotificationAction.plain(focusStopAction, labels.focusStop),
        ],
      ),
    ],
  ),
);

/// How a reminder of [deliveryMode] sounds on iOS. iOS has no channels:
/// silent modes make no sound, Strong uses the alarm sound, Gentle
/// full-screen the short beep, the rest the phone's default sound.
DarwinNotificationDetails darwinDetailsForMode(String deliveryMode) {
  final mode = deliveryModeFromValue(deliveryMode);
  if (mode.isSilent) {
    return const DarwinNotificationDetails(presentSound: false);
  }
  return DarwinNotificationDetails(
    presentSound: true,
    sound: mode.isStrong
        ? darwinSoundAlarm
        : (mode == DeliveryMode.gentleFullScreen ? darwinSoundGentle : null),
  );
}

/// Copies the notification sounds to Library/Sounds once. Nothing happens
/// off iOS; a failure only means the default sound is used.
Future<void> ensureDarwinNotificationSounds() async {
  if (kIsWeb || !Platform.isIOS) return;
  try {
    final library = await getLibraryDirectory();
    final folder = Directory(p.join(library.path, 'Sounds'));
    await folder.create(recursive: true);
    for (final name in const [darwinSoundAlarm, darwinSoundGentle]) {
      final file = File(p.join(folder.path, name));
      if (await file.exists()) continue;
      final data = await rootBundle.load('assets/sounds/$name');
      await file.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }
  } catch (error) {
    debugPrint('Notification sounds were not copied: $error');
  }
}
