import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'reminder_notification_service.dart';

// The weekly review notification (planner phase 2c): one gentle
// notification on the review day, local to the phone (the setting and the
// reviews sync, the notification does not). Planned in
// `goals/presentation/weekly_review_sync.dart`; handled here without the
// database.

/// Payload prefix; anything else is not a weekly review notification.
const weeklyReviewPayloadPrefix = 'weekly_review:';

const _idsKey = 'weekly_review_notification_ids';

/// Ids live in their own range, above every reminder id and the routine
/// nudges (0x50000000..0x5fffffff is shared, the hash keeps them apart).
int weeklyReviewNotificationId(String weekStart) {
  final hash = 'weekly_review|$weekStart'.codeUnits.fold<int>(
    23,
    (value, unit) => (value * 31 + unit) & 0x00ffffff,
  );
  return 0x5e000000 + hash;
}

/// One planned notification.
class WeeklyReviewNotice {
  const WeeklyReviewNotice({
    required this.weekStart,
    required this.at,
    required this.title,
    required this.body,
  });

  /// `yyyy-mm-dd` of the reviewed week's first day.
  final String weekStart;
  final DateTime at;
  final String title;
  final String body;

  int get id => weeklyReviewNotificationId(weekStart);

  @override
  bool operator ==(Object other) =>
      other is WeeklyReviewNotice &&
      other.weekStart == weekStart &&
      other.at == at &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(weekStart, at, title, body);

  @override
  String toString() => 'WeeklyReviewNotice($weekStart at $at)';
}

/// Taps on the notification ask the app to open the review.
final weeklyReviewOpenRequests = ValueNotifier<int>(0);

/// Handles a tap on the notification; false for any other notification.
bool handleWeeklyReviewResponse(NotificationResponse response) {
  final payload = response.payload;
  if (payload == null || !payload.startsWith(weeklyReviewPayloadPrefix)) {
    return false;
  }
  weeklyReviewOpenRequests.value++;
  return true;
}

NotificationDetails _details(
  String channelName,
  String channelDescription,
  String body,
) => NotificationDetails(
  android: AndroidNotificationDetails(
    ReminderNotificationService.channelGentleV6,
    channelName,
    channelDescription: channelDescription,
    icon: 'ic_stat_notification',
    importance: Importance.high,
    priority: Priority.high,
    onlyAlertOnce: true,
    category: AndroidNotificationCategory.reminder,
    visibility: NotificationVisibility.public,
    styleInformation: BigTextStyleInformation(body),
  ),
);

/// Replaces the scheduled weekly review notifications with [notices]: every
/// earlier one is cancelled first, then the new ones are scheduled (only a
/// couple, so nothing is skipped as "already there"; a sign-out cancels all
/// notifications without telling this file). [schedule] wraps each platform
/// call (the reminder service's sign-out fence).
Future<void> replaceWeeklyReviewNotices({
  required FlutterLocalNotificationsPlugin plugin,
  required List<WeeklyReviewNotice> notices,
  required String channelName,
  required String channelDescription,
  required bool exactAllowed,
  required Future<void> Function(Future<void> Function() call) schedule,
}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final previous = {
    for (final id in prefs.getStringList(_idsKey) ?? const <String>[])
      ?int.tryParse(id),
  };
  final next = {for (final notice in notices) notice.id};
  for (final id in previous) {
    if (!next.contains(id)) await plugin.cancel(id: id);
  }
  for (final notice in notices) {
    await schedule(
      () => plugin.zonedSchedule(
        id: notice.id,
        title: notice.title,
        body: notice.body,
        scheduledDate: tz.TZDateTime.from(notice.at, tz.local),
        notificationDetails: _details(
          channelName,
          channelDescription,
          notice.body,
        ),
        androidScheduleMode: exactAllowed
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '$weeklyReviewPayloadPrefix${notice.weekStart}',
      ),
    );
  }
  await prefs.setStringList(_idsKey, [for (final id in next) '$id']);
}
