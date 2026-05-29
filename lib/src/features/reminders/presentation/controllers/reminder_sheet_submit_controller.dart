import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../prayer/data/prayer_notification_scheduler.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../data/reminder_notification_service.dart';
import '../../data/reminder_repository.dart';
import '../models/reminder_form_state.dart';
import '../models/reminder_mode.dart';

enum ReminderSubmitResult { saved, permissionDenied }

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
        vibrationEnabled: form.vibrationEnabled,
      );
      await service.scheduleReminder(rule);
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
        vibrationEnabled: form.vibrationEnabled,
      );

      try {
        final settings = await _ref.read(prayerTimeSettingsProvider.future);
        if (settings.hasLocation) {
          await _ref
              .read(prayerNotificationSchedulerProvider)
              .scheduleRuleForDays(rule, settings);
        }
      } catch (_) {
        // Best-effort scheduling; the rolling window will retry later.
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
