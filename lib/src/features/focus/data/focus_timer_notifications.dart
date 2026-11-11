import 'dart:convert';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../reminders/data/notification_budget.dart';
import '../../reminders/data/notification_platform_settings.dart';
import '../../reminders/data/reminder_notification_service.dart';
import '../domain/focus_timer.dart';

// The running focus timer on the notification shade (phase 3a). Works
// without the database, so the Pause / Resume / Stop buttons also work
// from the background: the timer state lives in SharedPreferences, and the
// app saves the finished session when it next runs.

const _stateKey = 'focus_timer_state';
const _labelsKey = 'focus_timer_labels';

/// Payload of every timer notification.
const focusTimerPayload = 'focus_timer';

const focusPauseAction = 'focus_pause';
const focusResumeAction = 'focus_resume';
const focusStopAction = 'focus_stop';

/// The notification now; the planned phase changes use the ids after it.
const focusTimerNotificationId = 0x5f000100;
const _maxBoundaries = 48;

/// The texts of the notifications, in the app language when started.
class FocusTimerLabels {
  const FocusTimerLabels({
    required this.title,
    required this.work,
    required this.shortBreak,
    required this.longBreak,
    required this.paused,
    required this.finished,
    required this.pause,
    required this.resume,
    required this.stop,
    required this.channelName,
    required this.channelDescription,
  });

  /// Shown when the session has no link.
  final String title;
  final String work;
  final String shortBreak;
  final String longBreak;
  final String paused;

  /// "Focus finished" (the app saves it when opened).
  final String finished;
  final String pause;
  final String resume;
  final String stop;
  final String channelName;
  final String channelDescription;

  Map<String, String> toJson() => {
    'title': title,
    'work': work,
    'shortBreak': shortBreak,
    'longBreak': longBreak,
    'paused': paused,
    'finished': finished,
    'pause': pause,
    'resume': resume,
    'stop': stop,
    'channelName': channelName,
    'channelDescription': channelDescription,
  };

  static FocusTimerLabels? fromJson(Object? json) {
    if (json is! Map) return null;
    String read(String key) => json[key] is String ? json[key] as String : '';
    return FocusTimerLabels(
      title: read('title'),
      work: read('work'),
      shortBreak: read('shortBreak'),
      longBreak: read('longBreak'),
      paused: read('paused'),
      finished: read('finished'),
      pause: read('pause'),
      resume: read('resume'),
      stop: read('stop'),
      channelName: read('channelName'),
      channelDescription: read('channelDescription'),
    );
  }

  String phaseName(FocusPhaseKind kind) => switch (kind) {
    FocusPhaseKind.work => work,
    FocusPhaseKind.shortBreak => shortBreak,
    FocusPhaseKind.longBreak => longBreak,
  };
}

/// The saved timer, or null.
Future<FocusTimerState?> readFocusTimerState() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  return FocusTimerState.decode(prefs.getString(_stateKey));
}

Future<void> writeFocusTimerState(FocusTimerState? state) async {
  final prefs = await SharedPreferences.getInstance();
  if (state == null) {
    await prefs.remove(_stateKey);
  } else {
    await prefs.setString(_stateKey, state.encode());
  }
}

Future<FocusTimerLabels?> _readLabels() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_labelsKey);
  if (raw == null) return null;
  try {
    return FocusTimerLabels.fromJson(jsonDecode(raw));
  } catch (_) {
    return null;
  }
}

Future<void> writeFocusTimerLabels(FocusTimerLabels labels) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_labelsKey, jsonEncode(labels.toJson()));
}

/// Bumped whenever a notification button changed the timer, so the app can
/// reload it.
final focusTimerChanges = ValueNotifier<int>(0);

/// Taps on a timer notification ask the app to open the timer.
final focusTimerOpenRequests = ValueNotifier<int>(0);

AndroidNotificationDetails _android(
  FocusTimerLabels labels, {
  required String body,
  required bool ongoing,
  required bool silent,
  int? chronometerTo,
  bool countDown = true,
  Duration? timeout,
  List<AndroidNotificationAction> actions = const [],
}) => AndroidNotificationDetails(
  ReminderNotificationService.channelGentleV6,
  labels.channelName,
  channelDescription: labels.channelDescription,
  icon: 'ic_stat_notification',
  importance: Importance.high,
  priority: Priority.high,
  category: AndroidNotificationCategory.progress,
  visibility: NotificationVisibility.public,
  ongoing: ongoing,
  autoCancel: !ongoing,
  silent: silent,
  onlyAlertOnce: silent,
  showWhen: chronometerTo != null,
  when: chronometerTo,
  usesChronometer: chronometerTo != null,
  chronometerCountDown: chronometerTo != null && countDown,
  timeoutAfter: timeout?.inMilliseconds,
  styleInformation: BigTextStyleInformation(body),
  actions: actions,
);

/// The timer on iOS. The status notification (running, paused, finished)
/// goes to the list without a banner or a sound; a phase change shows
/// itself with a sound. [category] names the buttons.
DarwinNotificationDetails _darwin({required bool silent, String? category}) =>
    DarwinNotificationDetails(
      presentAlert: !silent,
      presentBanner: !silent,
      presentList: true,
      presentSound: !silent,
      categoryIdentifier: category,
    );

List<AndroidNotificationAction> _runningActions(FocusTimerLabels l) => [
  AndroidNotificationAction(focusPauseAction, l.pause),
  AndroidNotificationAction(focusStopAction, l.stop),
];

String _title(FocusTimerState state, FocusTimerLabels labels) =>
    state.link.label?.trim().isNotEmpty == true
    ? state.link.label!
    : labels.title;

/// Shows the timer as it is at [now] and plans its coming changes. Every
/// earlier timer notification is replaced. Nothing is shown for no timer.
Future<void> renderFocusTimerNotifications({
  required FlutterLocalNotificationsPlugin plugin,
  required FocusTimerState? state,
  required DateTime now,
  required bool exactAllowed,
  FocusTimerLabels? labels,
  Future<void> Function(Future<void> Function() call)? schedule,
}) async {
  for (var i = 0; i <= _maxBoundaries; i++) {
    await plugin.cancel(id: focusTimerNotificationId + i);
  }
  if (state == null) return;
  final l = labels ?? await _readLabels();
  if (l == null) return;
  Future<void> run(Future<void> Function() call) =>
      schedule == null ? call() : schedule(call);
  final title = _title(state, l);
  // An alarm clock: phones like ColorOS stretch exactAllowWhileIdle by up
  // to 20 minutes, so the break / end notice (and its sound) came late or
  // looked missing (adb test on 2026-11-09).
  final mode = exactAllowed
      ? AndroidScheduleMode.alarmClock
      : AndroidScheduleMode.inexactAllowWhileIdle;

  if (state.isFinished(now)) {
    await run(
      () => plugin.show(
        id: focusTimerNotificationId,
        title: title,
        body: l.finished,
        notificationDetails: NotificationDetails(
          android: _android(l, body: l.finished, ongoing: false, silent: true),
          iOS: _darwin(silent: true),
        ),
        payload: focusTimerPayload,
      ),
    );
    return;
  }

  final boundaries = state.boundaries(now);
  final nextAt = boundaries.isEmpty ? null : boundaries.first.at;
  final phase = state.phaseAt(now);
  final heading = phase == null ? title : '$title · ${l.phaseName(phase.kind)}';

  if (state.isPaused) {
    await run(
      () => plugin.show(
        id: focusTimerNotificationId,
        title: heading,
        body: l.paused,
        notificationDetails: NotificationDetails(
          android: _android(
            l,
            body: l.paused,
            ongoing: true,
            silent: true,
            actions: [
              AndroidNotificationAction(focusResumeAction, l.resume),
              AndroidNotificationAction(focusStopAction, l.stop),
            ],
          ),
          iOS: _darwin(silent: true, category: darwinCategoryFocusPaused),
        ),
        payload: focusTimerPayload,
      ),
    );
  } else {
    final countsUp = state.mode == FocusMode.stopwatch;
    final elapsed = state.runningSeconds(now);
    await run(
      () => plugin.show(
        id: focusTimerNotificationId,
        title: heading,
        body: phase == null ? l.work : l.phaseName(phase.kind),
        notificationDetails: NotificationDetails(
          android: _android(
            l,
            body: phase == null ? l.work : l.phaseName(phase.kind),
            ongoing: true,
            silent: true,
            chronometerTo: countsUp
                ? now.millisecondsSinceEpoch - elapsed * 1000
                : nextAt?.millisecondsSinceEpoch,
            countDown: !countsUp,
            timeout: nextAt?.difference(now),
            actions: _runningActions(l),
          ),
          iOS: _darwin(silent: true, category: darwinCategoryFocusRunning),
        ),
        payload: focusTimerPayload,
      ),
    );
  }

  // Each coming change shows itself (with a sound) and lasts until the
  // next one.
  // On iOS only the nearest changes are planned (64 pending notifications
  // in all); the rest follow when the timer is drawn again.
  final planned = focusBoundaryLimit(_maxBoundaries);
  for (var i = 0; i < boundaries.length && i < planned; i++) {
    final b = boundaries[i];
    final following = i + 1 < boundaries.length ? boundaries[i + 1].at : null;
    final next = b.next;
    final body = next == null ? l.finished : l.phaseName(next.kind);
    final details = next == null
        ? _android(l, body: body, ongoing: false, silent: false)
        : _android(
            l,
            body: body,
            ongoing: true,
            silent: false,
            chronometerTo: following?.millisecondsSinceEpoch,
            timeout: following?.difference(b.at),
            actions: _runningActions(l),
          );
    await run(
      () => plugin.zonedSchedule(
        id: focusTimerNotificationId + 1 + i,
        title: next == null ? title : '$title · $body',
        body: body,
        scheduledDate: tz.TZDateTime.from(b.at, tz.local),
        notificationDetails: NotificationDetails(
          android: details,
          iOS: _darwin(
            silent: false,
            category: next == null ? null : darwinCategoryFocusRunning,
          ),
        ),
        androidScheduleMode: mode,
        payload: focusTimerPayload,
      ),
    );
  }
}

/// Handles a tap or button of a timer notification; false for any other
/// notification. Needs no database, so it works in the background too.
Future<bool> handleFocusTimerResponse(
  FlutterLocalNotificationsPlugin plugin,
  NotificationResponse response, {
  bool background = false,
}) async {
  if (response.payload != focusTimerPayload) return false;
  try {
    final action = response.actionId;
    if (action == null || action.isEmpty) {
      focusTimerOpenRequests.value++;
      return true;
    }
    if (background) await _prepareBackground(plugin);
    final state = await readFocusTimerState();
    if (state == null) {
      await renderFocusTimerNotifications(
        plugin: plugin,
        state: null,
        now: DateTime.now(),
        exactAllowed: false,
      );
      return true;
    }
    final now = DateTime.now();
    final next = switch (action) {
      focusPauseAction => state.pause(now),
      focusResumeAction => state.resume(now),
      focusStopAction => state.stop(now),
      _ => state,
    };
    await writeFocusTimerState(next);
    await renderFocusTimerNotifications(
      plugin: plugin,
      state: next,
      now: now,
      // Was always false here, so a pause / resume from the notification
      // planned the coming phase changes inexactly.
      exactAllowed: await _canScheduleExact(plugin),
    );
    focusTimerChanges.value++;
  } catch (error) {
    debugPrint('Focus timer action failed: $error');
  }
  return true;
}

Future<bool> _canScheduleExact(FlutterLocalNotificationsPlugin plugin) async {
  try {
    return await plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.canScheduleExactNotifications() ??
        false;
  } catch (_) {
    return false;
  }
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
