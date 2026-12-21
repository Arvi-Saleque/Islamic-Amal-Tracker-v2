import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'reminder_notification_service.dart';

// One-time "read this ayah again" reminders (Quran step 05, screen 11).
// The reminders themselves are the user's own synced data (app_settings,
// `quran.ayah_reminders`); each phone schedules its own notifications
// from them with the reminder service's plugin, channel and sign-out
// fence, as the weekly review does. A tap opens the reader at the ayah.

/// Payload prefix, then `surah:ayah`; anything else is not one of these.
const quranAyahReminderPayloadPrefix = 'quran_ayah:';

const _idsKey = 'quran_ayah_reminder_notification_ids';

/// Ids in their own range (0x5c000000..), apart from every reminder id,
/// the routine nudges, the dhikr intervals and the weekly review.
int quranAyahReminderNotificationId(String reminderId) {
  final hash = 'quran_ayah|$reminderId'.codeUnits.fold<int>(
    29,
    (value, unit) => (value * 31 + unit) & 0x00ffffff,
  );
  return 0x5c000000 + hash;
}

/// One notification to schedule.
class QuranAyahReminderNotice {
  const QuranAyahReminderNotice({
    required this.reminderId,
    required this.surah,
    required this.ayah,
    required this.at,
    required this.title,
    required this.body,
  });

  final String reminderId;
  final int surah;
  final int ayah;
  final DateTime at;
  final String title;
  final String body;

  int get id => quranAyahReminderNotificationId(reminderId);

  String get payload => '$quranAyahReminderPayloadPrefix$surah:$ayah';

  @override
  bool operator ==(Object other) =>
      other is QuranAyahReminderNotice &&
      other.reminderId == reminderId &&
      other.surah == surah &&
      other.ayah == ayah &&
      other.at == at &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(reminderId, surah, ayah, at, title, body);
}

/// The ayah a tapped notification asks the app to open (`surah`,
/// `ayah`); the app root listens and opens the reader.
final quranAyahReminderOpenRequests = ValueNotifier<(int, int)?>(null);

/// The ayah in a payload of this kind, else null.
(int, int)? quranAyahFromPayload(String? payload) {
  if (payload == null || !payload.startsWith(quranAyahReminderPayloadPrefix)) {
    return null;
  }
  final parts = payload
      .substring(quranAyahReminderPayloadPrefix.length)
      .split(':');
  if (parts.length != 2) return null;
  final s = int.tryParse(parts[0]);
  final a = int.tryParse(parts[1]);
  if (s == null || a == null || s < 1 || s > 114 || a < 1) return null;
  return (s, a);
}

/// Handles a tap on an ayah reminder; false for any other notification.
bool handleQuranAyahReminderResponse(NotificationResponse response) {
  final payload = response.payload;
  if (payload == null || !payload.startsWith(quranAyahReminderPayloadPrefix)) {
    return false;
  }
  final ayah = quranAyahFromPayload(payload);
  if (ayah != null) {
    // A new record each time, so a second tap on the same ayah opens it.
    quranAyahReminderOpenRequests.value = null;
    quranAyahReminderOpenRequests.value = ayah;
  }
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
    category: AndroidNotificationCategory.reminder,
    visibility: NotificationVisibility.private,
    styleInformation: BigTextStyleInformation(body),
  ),
);

/// Replaces this phone's scheduled ayah reminders with [notices]: the
/// ones no longer wanted are cancelled, the rest scheduled again. [now]
/// skips any already past.
Future<void> replaceQuranAyahReminderNotices({
  required FlutterLocalNotificationsPlugin plugin,
  required List<QuranAyahReminderNotice> notices,
  required String channelName,
  required String channelDescription,
  required bool exactAllowed,
  required Future<void> Function(Future<void> Function() call) schedule,
  DateTime? now,
}) async {
  final time = now ?? DateTime.now();
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final previous = {
    for (final id in prefs.getStringList(_idsKey) ?? const <String>[])
      ?int.tryParse(id),
  };
  final wanted = [
    for (final n in notices)
      if (n.at.isAfter(time)) n,
  ];
  final next = {for (final n in wanted) n.id};
  for (final id in previous) {
    if (!next.contains(id)) await plugin.cancel(id: id);
  }
  for (final notice in wanted) {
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
        payload: notice.payload,
      ),
    );
  }
  await prefs.setStringList(_idsKey, [for (final id in next) '$id']);
}
