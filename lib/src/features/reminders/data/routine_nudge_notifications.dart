import 'dart:convert';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'notification_budget.dart';
import 'notification_platform_settings.dart';
import 'reminder_notification_service.dart';

// Automatic routine reminders ("nudges"): plain gentle notifications before
// a routine time starts and before it ends. They are local to the phone (the
// on/off setting syncs, the notifications do not), planned from the routine
// time registry (`routine_times/data/routine_nudges.dart`), and handled
// here without the database so their buttons also work from the background.

/// Payload prefix; anything else is not a nudge.
const routineNudgePayloadPrefix = 'routine_nudge:';

const routineNudgeSnoozeAction = 'routine_nudge_snooze';
const routineNudgeSkipAction = 'routine_nudge_skip';

/// How long "In 10 minutes" waits.
const routineNudgeSnooze = Duration(minutes: 10);

const _idsKey = 'routine_nudge_ids';
const _skipKey = 'routine_nudge_skips';

/// Ids live in their own range, above every reminder id (those are hashes
/// below 0x40000000 plus small offsets).
int routineNudgeNotificationId(String day, String key, String kind) {
  final hash = '$day|$key|$kind'.codeUnits.fold<int>(
    17,
    (value, unit) => (value * 31 + unit) & 0x0fffffff,
  );
  return 0x50000000 + hash;
}

/// One planned notification.
class RoutineNudge {
  const RoutineNudge({
    required this.day,
    required this.key,
    required this.kind,
    required this.at,
    required this.title,
    required this.body,
  });

  /// The day of the routine time, `yyyy-mm-dd`.
  final String day;

  /// The routine time key value (`after_fajr`, `time:<id>`).
  final String key;

  /// `start` or `end`.
  final String kind;
  final DateTime at;
  final String title;
  final String body;

  int get id => routineNudgeNotificationId(day, key, kind);

  @override
  bool operator ==(Object other) =>
      other is RoutineNudge &&
      other.day == day &&
      other.key == key &&
      other.kind == kind &&
      other.at == at &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(day, key, kind, at, title, body);

  @override
  String toString() => 'RoutineNudge($day $key $kind at $at)';
}

/// The button labels (stored in the payload so a snooze made in the
/// background shows the same buttons).
class RoutineNudgeLabels {
  const RoutineNudgeLabels({
    required this.snooze,
    required this.skip,
    required this.channelName,
    required this.channelDescription,
  });

  final String snooze;
  final String skip;
  final String channelName;
  final String channelDescription;

  Map<String, String> toJson() => {
    'snooze': snooze,
    'skip': skip,
    'channelName': channelName,
    'channelDescription': channelDescription,
  };

  static RoutineNudgeLabels? fromJson(Object? json) {
    if (json is! Map) return null;
    String? read(String k) => json[k] is String ? json[k] as String : null;
    final snooze = read('snooze');
    final skip = read('skip');
    if (snooze == null || skip == null) return null;
    return RoutineNudgeLabels(
      snooze: snooze,
      skip: skip,
      channelName: read('channelName') ?? '',
      channelDescription: read('channelDescription') ?? '',
    );
  }
}

String encodeRoutineNudgePayload(RoutineNudge nudge, RoutineNudgeLabels l) =>
    routineNudgePayloadPrefix +
    jsonEncode({
      'day': nudge.day,
      'key': nudge.key,
      'kind': nudge.kind,
      'title': nudge.title,
      'body': nudge.body,
      'labels': l.toJson(),
    });

({RoutineNudge nudge, RoutineNudgeLabels labels})? decodeRoutineNudgePayload(
  String? payload,
) {
  if (payload == null || !payload.startsWith(routineNudgePayloadPrefix)) {
    return null;
  }
  try {
    final json = jsonDecode(
      payload.substring(routineNudgePayloadPrefix.length),
    );
    if (json is! Map) return null;
    final labels = RoutineNudgeLabels.fromJson(json['labels']);
    final day = json['day'], key = json['key'], kind = json['kind'];
    if (labels == null || day is! String || key is! String || kind is! String) {
      return null;
    }
    return (
      nudge: RoutineNudge(
        day: day,
        key: key,
        kind: kind,
        at: DateTime.now(),
        title: json['title'] is String ? json['title'] as String : '',
        body: json['body'] is String ? json['body'] as String : '',
      ),
      labels: labels,
    );
  } catch (_) {
    return null;
  }
}

/// Notification look: the gentle reminder channel, with the two buttons.
NotificationDetails routineNudgeDetails(
  RoutineNudgeLabels labels,
  String body,
) => NotificationDetails(
  android: AndroidNotificationDetails(
    ReminderNotificationService.channelGentleV6,
    labels.channelName,
    channelDescription: labels.channelDescription,
    icon: 'ic_stat_notification',
    importance: Importance.high,
    priority: Priority.high,
    onlyAlertOnce: true,
    category: AndroidNotificationCategory.reminder,
    visibility: NotificationVisibility.public,
    styleInformation: BigTextStyleInformation(body),
    actions: [
      AndroidNotificationAction(
        routineNudgeSnoozeAction,
        labels.snooze,
        cancelNotification: true,
      ),
      AndroidNotificationAction(
        routineNudgeSkipAction,
        labels.skip,
        cancelNotification: true,
      ),
    ],
  ),
  iOS: const DarwinNotificationDetails(
    categoryIdentifier: darwinCategoryRoutineNudge,
  ),
);

/// "Skip today" choices: `day|key` (kept for a few days only).
Future<Set<String>> readRoutineNudgeSkips() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  return (prefs.getStringList(_skipKey) ?? const []).toSet();
}

/// Skips [key] on [day] (also the routine notifications' "skip today").
Future<void> addRoutineNudgeSkip(String day, String key) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final cutoff = DateTime.now().subtract(const Duration(days: 3));
  final kept = [
    for (final entry in prefs.getStringList(_skipKey) ?? const <String>[])
      if (DateTime.tryParse(entry.split('|').first)?.isAfter(cutoff) ?? false)
        entry,
  ];
  if (!kept.contains('$day|$key')) kept.add('$day|$key');
  await prefs.setStringList(_skipKey, kept);
}

/// Taps on a nudge ask the app to open the routine page.
final routineNudgeOpenRequests = ValueNotifier<int>(0);

/// Handles a tap or button of a nudge; false for any other notification.
/// Needs no database, so it works in the background isolate too.
Future<bool> handleRoutineNudgeResponse(
  FlutterLocalNotificationsPlugin plugin,
  NotificationResponse response, {
  bool background = false,
}) async {
  final decoded = decodeRoutineNudgePayload(response.payload);
  if (decoded == null) return false;
  final nudge = decoded.nudge;
  try {
    switch (response.actionId) {
      case routineNudgeSnoozeAction:
        if (background) await _prepareBackground(plugin);
        final at = tz.TZDateTime.now(tz.local).add(routineNudgeSnooze);
        await plugin.zonedSchedule(
          id: routineNudgeNotificationId(nudge.day, nudge.key, 'snooze'),
          title: nudge.title,
          body: nudge.body,
          scheduledDate: at,
          notificationDetails: routineNudgeDetails(decoded.labels, nudge.body),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: response.payload,
        );
      case routineNudgeSkipAction:
        if (background) await _prepareBackground(plugin);
        await addRoutineNudgeSkip(nudge.day, nudge.key);
        for (final kind in const ['start', 'end', 'snooze']) {
          await plugin.cancel(
            id: routineNudgeNotificationId(nudge.day, nudge.key, kind),
          );
        }
      default:
        routineNudgeOpenRequests.value++;
    }
  } catch (error) {
    debugPrint('Routine nudge action failed: $error');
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

/// Replaces the scheduled nudges with [nudges]: ids no longer planned are
/// cancelled, new or changed ones scheduled. [schedule] wraps each
/// platform call (the reminder service's sign-out fence).
Future<void> replaceRoutineNudges({
  required FlutterLocalNotificationsPlugin plugin,
  required List<RoutineNudge> nudges,
  required RoutineNudgeLabels labels,
  required bool exactAllowed,
  required Future<void> Function(Future<void> Function() call) schedule,
}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final previous = <int, String>{
    for (final entry in prefs.getStringList(_idsKey) ?? const <String>[])
      if (entry.split('=') case [final id, final sig]) ?int.tryParse(id): sig,
  };
  final next = <int, String>{};
  // iOS holds 64 pending notifications in all: the nearest ones get the
  // routine's share, the later ones are planned when the app runs again.
  for (final nudge in routineNudgesWithinBudget(nudges, (n) => n.at)) {
    final payload = encodeRoutineNudgePayload(nudge, labels);
    final sig = '${nudge.at.millisecondsSinceEpoch}:${payload.hashCode}';
    next[nudge.id] = sig;
    if (previous[nudge.id] == sig) continue;
    await schedule(
      () => plugin.zonedSchedule(
        id: nudge.id,
        title: nudge.title,
        body: nudge.body,
        scheduledDate: tz.TZDateTime.from(nudge.at, tz.local),
        notificationDetails: routineNudgeDetails(labels, nudge.body),
        androidScheduleMode: exactAllowed
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      ),
    );
  }
  for (final id in previous.keys) {
    if (!next.containsKey(id)) await plugin.cancel(id: id);
  }
  await prefs.setStringList(_idsKey, [
    for (final entry in next.entries) '${entry.key}=${entry.value}',
  ]);
}
