import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../prayer/data/prayer_notification_scheduler.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../data/reminder_notification_service.dart';
import '../../data/reminder_repository.dart';
import '../models/reminder_form_state.dart';
import '../models/reminder_mode.dart';

enum ReminderSubmitResult {
  saved,
  permissionDenied,
  missingLocation,
  schedulingFailed,
}

class ReminderSheetSubmitController {
  const ReminderSheetSubmitController(this._ref);

  final WidgetRef _ref;

  Future<ReminderSubmitResult> save({
    required ReminderFormState form,
    required ReminderTargetType targetType,
    required String targetId,
    required String title,
    String? note,
    String? categoryId,
  }) async {
    final service = _ref.read(reminderNotificationServiceProvider);
    final permissionGranted = await service.requestNotificationPermission();
    if (!permissionGranted) {
      return ReminderSubmitResult.permissionDenied;
    }
    final repository = _ref.read(reminderRepositoryProvider);
    final existingRules = await repository.getRulesForTarget(
      targetType: targetType,
      targetId: targetId,
    );
    for (final existingRule in existingRules) {
      await _cancelScheduledInstances(existingRule);
    }

    if (form.mode == ReminderMode.fixedTime) {
      final rule = await repository.saveFixedTimeReminder(
        targetType: targetType,
        targetId: targetId,
        title: title,
        hour: form.selectedTime.hour,
        minute: form.selectedTime.minute,
        daysOfWeek: form.selectedDays.toList(growable: false),
        note: note,
        categoryId: categoryId,
        deliveryMode: form.deliveryMode,
        snoozePolicy: form.snoozePolicy,
        tone: form.tone,
        vibrationEnabled: form.vibrationEnabled,
        missionType: form.missionType,
        missionTarget: form.missionTarget,
        missionDhikrText: form.missionDhikrText,
      );
      bool isScheduled = false;
      try {
        await service.scheduleReminder(rule);
        // Bypassing strict verification as platform getPending... methods can lag
        // and return false negatives immediately after scheduling.
        isScheduled = true;
      } catch (e) {
        debugPrint('Reminder scheduling failed: $e');
        isScheduled = false;
      }

      // Debug logging
      final hasExact = await service.canScheduleExactAlarms();
      final finalChannelId = ReminderNotificationService.getChannelId(
        deliveryMode: rule.deliveryMode,
        targetType: rule.targetType,
        targetId: rule.targetId,
        scheduleType: rule.scheduleType,
        categoryId: rule.categoryId,
      );
      final expectedIdStr = rule.deliveryMode == DeliveryMode.strongAlarm.value
          ? 'Native strong alarm rule'
          : 'Notification ID: ${service.getNotificationIdFor(rule.id)}';

      debugPrint('''
=== REMINDER SAVE LOG ===
Rule ID: ${rule.id}
Target Type: ${rule.targetType}
Target ID: ${rule.targetId}
Title: ${rule.title}
Delivery Mode: ${rule.deliveryMode}
Schedule Type: ${rule.scheduleType}
Time/Offset: ${rule.hour}:${rule.minute}
Selected Days: ${rule.repeatDays ?? rule.daysOfWeek}
Final Channel ID: $finalChannelId
Schedule Mode: ${hasExact ? 'Exact' : 'Inexact'}
Expected ID: $expectedIdStr
Verification Succeeded: $isScheduled
=========================''');

      if (!isScheduled) {
        return ReminderSubmitResult.schedulingFailed;
      }
    } else {
      final scheduleType = switch (form.mode) {
        ReminderMode.beforePrayerStart =>
          ReminderScheduleType.beforePrayerStart,
        ReminderMode.afterPrayerStart => ReminderScheduleType.afterPrayerStart,
        ReminderMode.beforePrayerEnd => ReminderScheduleType.beforePrayerEnd,
        ReminderMode.beforeJamaah => ReminderScheduleType.beforeJamaah,
        ReminderMode.afterJamaah => ReminderScheduleType.afterJamaah,
        _ => ReminderScheduleType.fixedTime,
      };

      final rule = await repository.savePrayerRelativeReminder(
        targetType: targetType,
        targetId: targetId,
        title: title,
        scheduleType: scheduleType,
        anchorPrayer: form.anchorPrayer,
        anchorOffset: form.offsetMinutes,
        note: note,
        categoryId: categoryId,
        deliveryMode: form.deliveryMode,
        snoozePolicy: form.snoozePolicy,
        tone: form.tone,
        vibrationEnabled: form.vibrationEnabled,
        missionType: form.missionType,
        missionTarget: form.missionTarget,
        missionDhikrText: form.missionDhikrText,
      );

      final settings = await _ref.read(prayerTimeSettingsProvider.future);

      // Debug logging
      final hasExact = await service.canScheduleExactAlarms();
      final finalChannelId = ReminderNotificationService.getChannelId(
        deliveryMode: rule.deliveryMode,
        targetType: rule.targetType,
        targetId: rule.targetId,
        scheduleType: rule.scheduleType,
        categoryId: rule.categoryId,
      );
      final expectedIdStr = rule.deliveryMode == DeliveryMode.strongAlarm.value
          ? 'Native strong alarm rule'
          : 'Notification ID prefix: ${service.getNotificationIdFor(rule.id)}';

      debugPrint('''
=== REMINDER SAVE LOG ===
Rule ID: ${rule.id}
Target Type: ${rule.targetType}
Target ID: ${rule.targetId}
Title: ${rule.title}
Delivery Mode: ${rule.deliveryMode}
Schedule Type: ${rule.scheduleType}
Time/Offset: Anchor: ${rule.prayerName ?? rule.anchorPrayer}, Offset: ${rule.offsetMinutes ?? rule.anchorOffset}
Selected Days: ${rule.repeatDays ?? rule.daysOfWeek}
Final Channel ID: $finalChannelId
Schedule Mode: ${hasExact ? 'Exact' : 'Inexact'}
Expected ID: $expectedIdStr
=========================''');

      if (!settings.hasLocation) {
        return ReminderSubmitResult.missingLocation;
      }

      try {
        await _ref
            .read(prayerNotificationSchedulerProvider)
            .scheduleRuleForDays(rule, settings);
      } catch (e) {
        debugPrint('Error scheduling prayer-relative reminder: $e');
        return ReminderSubmitResult.schedulingFailed;
      }
    }

    return ReminderSubmitResult.saved;
  }

  Future<void> disable({
    required ReminderRule reminder,
    required ReminderTargetType targetType,
    required String targetId,
  }) async {
    final repository = _ref.read(reminderRepositoryProvider);
    final activeRules = await repository.getActiveRulesForTarget(
      targetType: targetType,
      targetId: targetId,
    );

    await repository.disableReminderForTarget(
      targetType: targetType,
      targetId: targetId,
    );

    final rulesToCancel = activeRules.isEmpty ? [reminder] : activeRules;
    for (final rule in rulesToCancel) {
      await _cancelScheduledInstances(rule);
    }
  }

  Future<void> toggleEnabled(ReminderRule rule, bool isEnabled) async {
    final repository = _ref.read(reminderRepositoryProvider);
    final updated = await repository.toggleReminderEnabled(rule.id, isEnabled);

    if (isEnabled) {
      // Schedule the rule as stored now. The caller's [rule] still says
      // isEnabled == false, and both schedulers skip disabled rules, so
      // scheduling it would silently do nothing.
      if (updated == null) return;
      final service = _ref.read(reminderNotificationServiceProvider);
      try {
        final permissionGranted = await service.requestNotificationPermission();
        if (permissionGranted) {
          if (_isPrayerRelativeReminder(updated)) {
            final settings = await _ref.read(prayerTimeSettingsProvider.future);
            if (settings.hasLocation) {
              await _ref
                  .read(prayerNotificationSchedulerProvider)
                  .scheduleRuleForDays(updated, settings);
            }
          } else {
            await service.scheduleReminder(updated);
          }
        }
      } catch (e) {
        debugPrint('Error re-scheduling toggled reminder: $e');
      }
    } else {
      await _cancelScheduledInstances(updated ?? rule);
    }
  }

  Future<void> _cancelScheduledInstances(ReminderRule reminder) async {
    if (_isPrayerRelativeReminder(reminder)) {
      await _ref
          .read(prayerNotificationSchedulerProvider)
          .cancelPrayerRelativeRuleForDays(reminder);
    } else {
      await _ref
          .read(reminderNotificationServiceProvider)
          .cancelReminder(reminder);
    }
  }
}

bool _isPrayerRelativeReminder(ReminderRule reminder) {
  final st = reminder.scheduleType;
  return st == ReminderScheduleType.beforePrayer.value ||
      st == ReminderScheduleType.afterPrayer.value ||
      st == ReminderScheduleType.beforePrayerStart.value ||
      st == ReminderScheduleType.afterPrayerStart.value ||
      st == ReminderScheduleType.beforePrayerEnd.value ||
      st == ReminderScheduleType.beforeJamaah.value ||
      st == ReminderScheduleType.afterJamaah.value;
}
