import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/data/prayer_time_service.dart';
import 'dhikr_interval_ios_notifications.dart';
import 'dhikr_interval_ios_plan.dart';
import 'dhikr_interval_service.dart';
import 'dhikr_interval_settings.dart';
import 'notification_budget.dart';
import 'notification_platform_settings.dart';
import 'reminder_notification_service.dart';

int _minuteOf(TimeOfDay time) => time.hour * 60 + time.minute;

/// Plans today's Durood/Istighfar reminder times from [settings] and the
/// prayer times, and replaces the pending iOS notifications with them.
/// Without a location Fajr counts as 05:00 and no prayer is avoided, as on
/// Android.
Future<bool> scheduleDhikrOnIos(
  Ref ref,
  List<DhikrIntervalSettings> settings,
  AppLocalizations l10n,
) async {
  final notifications = ref.read(reminderNotificationServiceProvider);
  await notifications.initialize();

  var fajrMinute = dhikrFallbackFajrMinute;
  var prayerStarts = const <int>[];
  final now = DateTime.now();
  try {
    final prayerSettings = await ref.read(prayerTimeSettingsProvider.future);
    if (prayerSettings.hasLocation) {
      final times = calculatePrayerTimes(prayerSettings, now);
      fajrMinute = _minuteOf(times.fajr);
      prayerStarts = [
        _minuteOf(times.dhuhr),
        _minuteOf(times.asr),
        _minuteOf(times.maghrib),
        _minuteOf(times.isha),
      ];
    }
  } catch (_) {
    // Keep the fallback times.
  }

  final slots = planDhikrIosSlots(
    settings,
    fajrMinute: fajrMinute,
    prayerStartMinutes: prayerStarts,
    limit: iosDhikrSlots,
  );

  final labels = dhikrIntervalNativeLabels(l10n, settings);
  final changed = await writeDhikrDoneLabels(
    durood: labels.duroodDone,
    istighfar: labels.istighfarDone,
  );
  if (changed) await notifications.refreshNotificationButtonTexts();

  await replaceDhikrIosNotifications(
    plugin: notifications.plugin,
    slots: slots,
    texts: DhikrIosTexts(
      duroodTitle: labels.duroodTitle,
      duroodBody: labels.duroodBody,
      istighfarTitle: labels.istighfarTitle,
      istighfarBody: labels.istighfarBody,
      bothTitle: labels.bothTitle,
      bothBody: labels.bothBody,
    ),
    amounts: {for (final s in settings) s.kind: s.countPerTap},
    audio: {for (final s in settings) s.kind: s.audio},
    now: now,
    schedule: notifications.schedulePluginNotification,
  );
  return true;
}
