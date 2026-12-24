import 'dart:convert';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../quran_journey/domain/journey_reminder_plan.dart';
import 'notification_platform_settings.dart';
import 'reminder_notification_service.dart';

// Daily Quran Journey reminders (quran-daily-journey.md, J4). They go
// through the reminder service's plugin, channels and sign-out fence, as
// the routine nudges and the ayah reminders do; no scheduler of their
// own. The plan comes from the journey (journey_reminder_plan.dart) and is
// made again whenever the journey, the day, the prayer times or the
// language change, so a reminder always says what is left.

/// Payload prefix, then JSON; anything else is not one of these.
const quranJourneyReminderPayloadPrefix = 'quran_journey:';

/// Buttons. A tap on the notification itself counts as "read".
const quranJourneyReadAction = 'quran_journey_read';
const quranJourneyListenAction = 'quran_journey_listen';
const quranJourneyLaterAction = 'quran_journey_later';

const _idsKey = 'quran_journey_reminder_notification_ids';
const _handledKey = 'quran_journey_reminder_handled_days';

/// What the person asked for from a journey reminder.
enum JourneyReminderAction { read, listen }

/// One answered reminder, for the app to act on (open the journey, or
/// start listening: the person's tap is the start, never the reminder).
class JourneyReminderOpen {
  const JourneyReminderOpen(this.action, this.dayKey);

  final JourneyReminderAction action;
  final String dayKey;
}

/// The app listens and opens the journey; a new value for every tap.
final quranJourneyReminderOpenRequests = ValueNotifier<JourneyReminderOpen?>(
  null,
);

/// The words of a reminder, in the app's language at planning time
/// (kept in the payload, so "later" works with the app closed).
class JourneyReminderTexts {
  const JourneyReminderTexts({
    required this.title,
    required this.body,
    required this.read,
    required this.listen,
    required this.later,
    required this.channelName,
    required this.channelDescription,
  });

  final String title;
  final String body;
  final String read;
  final String listen;
  final String later;
  final String channelName;
  final String channelDescription;

  Map<String, Object?> toJson() => {
    't': title,
    'b': body,
    'r': read,
    'li': listen,
    'la': later,
    'cn': channelName,
    'cd': channelDescription,
  };

  static JourneyReminderTexts? fromJson(Object? json) {
    if (json is! Map) return null;
    String? s(String k) => json[k] is String ? json[k] as String : null;
    final title = s('t');
    final body = s('b');
    if (title == null || body == null) return null;
    return JourneyReminderTexts(
      title: title,
      body: body,
      read: s('r') ?? 'Read',
      listen: s('li') ?? 'Listen',
      later: s('la') ?? 'Later',
      channelName: s('cn') ?? '',
      channelDescription: s('cd') ?? '',
    );
  }
}

/// A reminder with its words.
class JourneyReminderEntry {
  const JourneyReminderEntry(this.notice, this.texts);

  final JourneyReminderNotice notice;
  final JourneyReminderTexts texts;

  String get payload =>
      '$quranJourneyReminderPayloadPrefix'
      '${jsonEncode({'n': notice.toJson(), 'x': texts.toJson()})}';

  static JourneyReminderEntry? fromPayload(String? payload) {
    if (payload == null ||
        !payload.startsWith(quranJourneyReminderPayloadPrefix)) {
      return null;
    }
    try {
      final json = jsonDecode(
        payload.substring(quranJourneyReminderPayloadPrefix.length),
      );
      if (json is! Map) return null;
      final notice = JourneyReminderNotice.fromJson(json['n']);
      final texts = JourneyReminderTexts.fromJson(json['x']);
      if (notice == null || texts == null) return null;
      return JourneyReminderEntry(notice, texts);
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is JourneyReminderEntry &&
      other.notice == notice &&
      other.payload == payload;

  @override
  int get hashCode => Object.hash(notice, payload);
}

/// The channel of a style: the same ones the app's own silent, gentle and
/// strong reminders use.
String journeyReminderChannel(String style) => switch (style) {
  'silent' => ReminderNotificationService.channelSoft,
  'strong' => ReminderNotificationService.channelStrongAlarmFallback,
  _ => ReminderNotificationService.channelGentleV6,
};

/// The notification: the style's channel and loudness, and the buttons
/// read (or continue), listen and, while allowed, "later".
NotificationDetails journeyReminderDetails(JourneyReminderEntry entry) {
  final style = entry.notice.style;
  final strong = style == 'strong';
  final silent = style == 'silent';
  final texts = entry.texts;
  return NotificationDetails(
    android: AndroidNotificationDetails(
      journeyReminderChannel(style),
      texts.channelName,
      channelDescription: texts.channelDescription,
      icon: 'ic_stat_notification',
      importance: silent
          ? Importance.defaultImportance
          : (strong ? Importance.max : Importance.high),
      priority: silent
          ? Priority.defaultPriority
          : (strong ? Priority.max : Priority.high),
      playSound: !silent,
      sound: strong ? const RawResourceAndroidNotificationSound('alarm') : null,
      enableVibration: !silent,
      onlyAlertOnce: true,
      category: strong
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      styleInformation: BigTextStyleInformation(texts.body),
      // Gone by midnight: a reminder of yesterday is no use.
      timeoutAfter: _untilMidnight(entry.notice.at),
      actions: [
        AndroidNotificationAction(
          quranJourneyReadAction,
          texts.read,
          showsUserInterface: true,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          quranJourneyListenAction,
          texts.listen,
          showsUserInterface: true,
          cancelNotification: true,
        ),
        if (entry.notice.canSnooze)
          AndroidNotificationAction(
            quranJourneyLaterAction,
            texts.later,
            cancelNotification: true,
          ),
      ],
    ),
    iOS: DarwinNotificationDetails(presentSound: !silent),
  );
}

int? _untilMidnight(DateTime at) {
  final end = DateTime(at.year, at.month, at.day + 1);
  final ms = end.difference(at).inMilliseconds;
  return ms > 0 ? ms : null;
}

/// Replaces this phone's scheduled journey reminders with [entries]. A
/// "later" one stays only while its day is still open ([openDays]); every
/// other one no longer wanted is cancelled. Past times are skipped.
Future<void> replaceJourneyReminderNotices({
  required FlutterLocalNotificationsPlugin plugin,
  required List<JourneyReminderEntry> entries,
  required Set<String> openDays,
  required bool exactAllowed,
  required Future<void> Function(Future<void> Function() call) schedule,
  DateTime? now,
}) async {
  final time = now ?? DateTime.now();
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final previous = prefs.getStringList(_idsKey) ?? const <String>[];
  final wanted = [
    for (final e in entries)
      if (e.notice.at.isAfter(time)) e,
  ];
  final next = <String>{for (final e in wanted) '${e.notice.id}'};
  // "later" ones are kept as "id|day" while their day is still open.
  for (final kept in previous) {
    final parts = kept.split('|');
    final id = int.tryParse(parts.first);
    if (id == null) continue;
    if (parts.length == 2) {
      if (openDays.contains(parts[1])) {
        next.add(kept);
        continue;
      }
    } else if (next.contains(kept)) {
      continue;
    }
    await plugin.cancel(id: id);
  }
  for (final e in wanted) {
    await schedule(
      () => plugin.zonedSchedule(
        id: e.notice.id,
        title: e.texts.title,
        body: e.texts.body,
        scheduledDate: tz.TZDateTime.from(e.notice.at, tz.local),
        notificationDetails: journeyReminderDetails(e),
        androidScheduleMode: exactAllowed
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: e.payload,
      ),
    );
  }
  await prefs.setStringList(_idsKey, next.toList());
}

/// Days on which a journey reminder was already answered (opened, read or
/// listened). No more reminders ring that day.
Future<Set<String>> journeyReminderHandledDays() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  return (prefs.getStringList(_handledKey) ?? const <String>[]).toSet();
}

Future<void> _markHandled(String dayKey) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final days = {...prefs.getStringList(_handledKey) ?? const <String>[]}
    ..add(dayKey);
  final sorted = days.toList()..sort();
  // A week is enough: planning only looks three days ahead.
  final keep = sorted.length > 7 ? sorted.sublist(sorted.length - 7) : sorted;
  await prefs.setStringList(_handledKey, keep);
}

Future<void> _rememberLater(JourneyReminderNotice later) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final ids = {...prefs.getStringList(_idsKey) ?? const <String>[]}
    ..add('${later.id}|${later.dayKey}');
  await prefs.setStringList(_idsKey, ids.toList());
}

/// Handles a tap or a button on a journey reminder; false for any other
/// notification. "Later" schedules one more (at most
/// [journeyReminderLaterLimit] a day); read and listen mark the day as
/// answered, take the day's other reminders away and ask the app to open
/// the journey. Nothing plays until the app shows and the person chose
/// "listen".
Future<bool> handleQuranJourneyReminderResponse(
  FlutterLocalNotificationsPlugin plugin,
  NotificationResponse response, {
  bool background = false,
  DateTime Function() now = DateTime.now,
}) async {
  final entry = JourneyReminderEntry.fromPayload(response.payload);
  if (entry == null) {
    return response.payload?.startsWith(quranJourneyReminderPayloadPrefix) ??
        false;
  }
  final notice = entry.notice;
  try {
    if (response.actionId == quranJourneyLaterAction) {
      if (!notice.canSnooze) return true;
      if (background) await _prepareBackground(plugin);
      final later = notice.later(now());
      final next = JourneyReminderEntry(later, entry.texts);
      final exact =
          await plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.canScheduleExactNotifications() ??
          false;
      await plugin.zonedSchedule(
        id: later.id,
        title: next.texts.title,
        body: next.texts.body,
        scheduledDate: tz.TZDateTime.from(later.at, tz.local),
        notificationDetails: journeyReminderDetails(next),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: next.payload,
      );
      await _rememberLater(later);
      return true;
    }
    final action = response.actionId == quranJourneyListenAction
        ? JourneyReminderAction.listen
        : JourneyReminderAction.read;
    // The app's answer first (a new value each time, so a second tap is
    // seen too); then the day is marked and its other reminders go.
    quranJourneyReminderOpenRequests.value = null;
    quranJourneyReminderOpenRequests.value = JourneyReminderOpen(
      action,
      notice.dayKey,
    );
    await _markHandled(notice.dayKey);
    for (final kind in JourneyReminderKind.values) {
      await plugin.cancel(
        id: journeyReminderNotificationId(notice.dayKey, kind),
      );
    }
  } catch (error) {
    debugPrint('Quran journey reminder action failed: $error');
  }
  return true;
}

Future<void> _prepareBackground(FlutterLocalNotificationsPlugin plugin) async {
  DartPluginRegistrant.ensureInitialized();
  WidgetsFlutterBinding.ensureInitialized();
  tz_data.initializeTimeZones();
  try {
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
  } catch (_) {
    tz.setLocalLocation(tz.UTC);
  }
  await plugin.initialize(
    settings: notificationInitializationSettings(
      await readNotificationActionLabels(),
    ),
  );
}

/// Shows [entry] at once (the developer page's test).
Future<void> showJourneyReminderNow(
  FlutterLocalNotificationsPlugin plugin,
  JourneyReminderEntry entry,
) => plugin.show(
  id: entry.notice.id,
  title: entry.texts.title,
  body: entry.texts.body,
  notificationDetails: journeyReminderDetails(entry),
  payload: entry.payload,
);

/// Forgets which days were answered (the developer page's reset).
Future<void> clearJourneyReminderHandledDays() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_handledKey);
}
