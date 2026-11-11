import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'dhikr_interval_ios_plan.dart';
import 'dhikr_interval_settings.dart';
import 'notification_platform_settings.dart';

/// Durood/Istighfar reminders on iOS. Android arms one native alarm after
/// the other (`DhikrIntervalScheduler.kt`); iOS cannot run code when a
/// notification fires, so every reminder time of the day is a daily
/// repeating notification. They keep ringing without the app, and are
/// planned again (new Fajr, new settings) whenever the app runs.

const dhikrIosPayloadPrefix = 'dhikr_ios:';
const dhikrIosDoneDuroodAction = 'dhikr_done_durood';
const dhikrIosDoneIstighfarAction = 'dhikr_done_istighfar';

/// Notification ids: one per minute of the day, above every other id range.
const dhikrIosNotificationIdBase = 0x5d000000;

const _idsKey = 'dhikr_ios_ids';
const _pendingKey = 'dhikr_ios_pending';

/// Bumped when a "Recited" tap was stored while the app is open.
final dhikrIosPendingChanges = ValueNotifier<int>(0);

class DhikrIosTexts {
  const DhikrIosTexts({
    required this.duroodTitle,
    required this.duroodBody,
    required this.istighfarTitle,
    required this.istighfarBody,
    required this.bothTitle,
    required this.bothBody,
  });

  final String duroodTitle;
  final String duroodBody;
  final String istighfarTitle;
  final String istighfarBody;
  final String bothTitle;
  final String bothBody;
}

/// A "Recited" tap waiting to be added to the tracker.
class DhikrIosPendingTap {
  const DhikrIosPendingTap({
    required this.kind,
    required this.amount,
    required this.at,
  });

  final DhikrIntervalKind kind;
  final int amount;
  final DateTime at;

  String encode() => jsonEncode({
    'kind': kind.id,
    'amount': amount,
    'at': at.toIso8601String(),
  });

  static DhikrIosPendingTap? tryDecode(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return null;
      final kind = _kindOf(json['kind']);
      final amount = json['amount'];
      final at = DateTime.tryParse('${json['at']}');
      if (kind == null || amount is! int || amount <= 0 || at == null) {
        return null;
      }
      return DhikrIosPendingTap(kind: kind, amount: amount, at: at);
    } catch (_) {
      return null;
    }
  }
}

DhikrIntervalKind? _kindOf(Object? id) {
  for (final kind in DhikrIntervalKind.values) {
    if (kind.id == id) return kind;
  }
  return null;
}

String encodeDhikrIosPayload(
  List<DhikrIntervalKind> kinds,
  Map<DhikrIntervalKind, int> amounts,
) =>
    dhikrIosPayloadPrefix +
    jsonEncode({
      'kinds': [for (final kind in kinds) kind.id],
      'amounts': {for (final kind in kinds) kind.id: amounts[kind] ?? 1},
    });

/// What one tap on [kind]'s button of a notification with [payload] adds;
/// null when the payload is not a dhikr reminder or lacks the kind.
int? dhikrIosAmountOf(String? payload, DhikrIntervalKind kind) {
  if (payload == null || !payload.startsWith(dhikrIosPayloadPrefix)) {
    return null;
  }
  try {
    final json = jsonDecode(payload.substring(dhikrIosPayloadPrefix.length));
    if (json is! Map) return null;
    final amounts = json['amounts'];
    final amount = amounts is Map ? amounts[kind.id] : null;
    return amount is int && amount > 0 ? amount : null;
  } catch (_) {
    return null;
  }
}

String _categoryFor(List<DhikrIntervalKind> kinds) {
  if (kinds.length > 1) return darwinCategoryDhikrBoth;
  return kinds.first == DhikrIntervalKind.durood
      ? darwinCategoryDhikrDurood
      : darwinCategoryDhikrIstighfar;
}

/// Replaces the day's reminders with [slots]. A reminder that is already
/// pending with the same content is left alone. [audio] says which kinds
/// make a sound, [amounts] what "Recited" adds per kind. [schedule] wraps
/// each platform call (the reminder service's sign-out fence).
Future<void> replaceDhikrIosNotifications({
  required FlutterLocalNotificationsPlugin plugin,
  required List<DhikrIosSlot> slots,
  required DhikrIosTexts texts,
  required Map<DhikrIntervalKind, int> amounts,
  required Map<DhikrIntervalKind, bool> audio,
  required DateTime now,
  required Future<void> Function(Future<void> Function() call) schedule,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final previous = <int, String>{
    for (final entry in prefs.getStringList(_idsKey) ?? const <String>[])
      if (entry.split('=') case [final id, final sig]) ?int.tryParse(id): sig,
  };
  // A sign-out cancels every notification without telling this file, so
  // the stored list alone cannot be trusted.
  Set<int>? pending;
  try {
    pending = {
      for (final request in await plugin.pendingNotificationRequests())
        request.id,
    };
  } catch (_) {
    pending = null;
  }

  final next = <int, String>{};
  for (final slot in slots) {
    if (slot.kinds.isEmpty) continue;
    final id = dhikrIosNotificationIdBase + slot.minuteOfDay;
    final both = slot.kinds.length > 1;
    final durood = slot.kinds.first == DhikrIntervalKind.durood;
    final title = both
        ? texts.bothTitle
        : (durood ? texts.duroodTitle : texts.istighfarTitle);
    final body = both
        ? texts.bothBody
        : (durood ? texts.duroodBody : texts.istighfarBody);
    final sound = slot.kinds.any((kind) => audio[kind] ?? true);
    final payload = encodeDhikrIosPayload(slot.kinds, amounts);
    final sig = Object.hash(title, body, sound, payload).toString();
    next[id] = sig;
    if (previous[id] == sig && (pending?.contains(id) ?? false)) continue;

    var at = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      slot.minuteOfDay ~/ 60,
      slot.minuteOfDay % 60,
    );
    if (!at.isAfter(tz.TZDateTime.from(now, tz.local))) {
      at = at.add(const Duration(days: 1));
    }
    await schedule(
      () => plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: at,
        notificationDetails: NotificationDetails(
          iOS: DarwinNotificationDetails(
            presentSound: sound,
            categoryIdentifier: _categoryFor(slot.kinds),
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      ),
    );
  }
  for (final id in {...previous.keys, ...?pending}) {
    final isDhikrId =
        id >= dhikrIosNotificationIdBase &&
        id < dhikrIosNotificationIdBase + 24 * 60;
    if (isDhikrId && !next.containsKey(id)) await plugin.cancel(id: id);
  }
  await prefs.setStringList(_idsKey, [
    for (final entry in next.entries) '${entry.key}=${entry.value}',
  ]);
}

/// Handles a tap or a "Recited" button of a dhikr reminder; false for any
/// other notification. Only SharedPreferences is touched, so it also runs
/// in the background isolate; the app adds the count when it next runs.
Future<bool> handleDhikrIosResponse(NotificationResponse response) async {
  final payload = response.payload;
  if (payload == null || !payload.startsWith(dhikrIosPayloadPrefix)) {
    return false;
  }
  final kind = switch (response.actionId) {
    dhikrIosDoneDuroodAction => DhikrIntervalKind.durood,
    dhikrIosDoneIstighfarAction => DhikrIntervalKind.istighfar,
    _ => null,
  };
  // A plain tap only opens the app.
  if (kind == null) return true;
  final amount = dhikrIosAmountOf(payload, kind);
  if (amount == null) return true;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    await prefs.setStringList(_pendingKey, [
      ...prefs.getStringList(_pendingKey) ?? const <String>[],
      DhikrIosPendingTap(
        kind: kind,
        amount: amount,
        at: DateTime.now(),
      ).encode(),
    ]);
    dhikrIosPendingChanges.value++;
  } catch (error) {
    debugPrint('Dhikr reminder tap was not stored: $error');
  }
  return true;
}

/// Drops the stored taps (sign-out). The notifications themselves go with
/// the plugin's cancelAll; the id list is checked against what is pending.
Future<void> clearDhikrIosPendingTaps() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingKey);
  } catch (error) {
    debugPrint('Dhikr reminder taps were not cleared: $error');
  }
}

/// The stored "Recited" taps, removed from the store.
Future<List<DhikrIosPendingTap>> takeDhikrIosPendingTaps() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final raw = prefs.getStringList(_pendingKey) ?? const <String>[];
  if (raw.isEmpty) return const [];
  await prefs.remove(_pendingKey);
  return [for (final entry in raw) ?DhikrIosPendingTap.tryDecode(entry)];
}
