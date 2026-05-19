import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../data/reminder_repository.dart';
import '../models/reminder_form_state.dart';
import '../models/reminder_mode.dart';

const reminderPrayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

class ReminderFormController extends ValueNotifier<ReminderFormState> {
  ReminderFormController({
    ReminderRule? reminder,
    String? initialScheduleType,
    int? initialHour,
    int? initialMinute,
    String? initialAnchorPrayer,
    int? initialOffsetMinutes,
    List<int>? initialWeekdays,
  }) : super(
          _initialState(
            reminder,
            initialScheduleType: initialScheduleType,
            initialHour: initialHour,
            initialMinute: initialMinute,
            initialAnchorPrayer: initialAnchorPrayer,
            initialOffsetMinutes: initialOffsetMinutes,
            initialWeekdays: initialWeekdays,
          ),
        );

  static ReminderFormState _initialState(
    ReminderRule? reminder, {
    String? initialScheduleType,
    int? initialHour,
    int? initialMinute,
    String? initialAnchorPrayer,
    int? initialOffsetMinutes,
    List<int>? initialWeekdays,
  }) {
    final schedType = reminder?.scheduleType ?? initialScheduleType;
    final mode = switch (schedType) {
      'before_prayer' => ReminderMode.beforePrayer,
      'after_prayer' => ReminderMode.afterPrayer,
      _ => ReminderMode.fixedTime,
    };

    final hour = reminder?.hour ?? initialHour;
    final minute = reminder?.minute ?? initialMinute;
    final selectedTime = hour == null || minute == null
        ? TimeOfDay.now()
        : TimeOfDay(hour: hour, minute: minute);

    final days = reminder != null
        ? decodeReminderDaysOfWeek(reminder.daysOfWeek).toSet()
        : (initialWeekdays != null ? initialWeekdays.toSet() : <int>{});

    return ReminderFormState(
      selectedTime: selectedTime,
      selectedDays: days,
      mode: mode,
      anchorPrayer: reminder?.anchorPrayer ?? initialAnchorPrayer ?? 'fajr',
      offsetMinutes:
          reminder?.anchorOffset?.abs() ?? initialOffsetMinutes?.abs() ?? 15,
      saving: false,
    );
  }

  void setTime(TimeOfDay selectedTime) {
    value = value.copyWith(selectedTime: selectedTime);
  }

  void setDays(Set<int> selectedDays) {
    value = value.copyWith(selectedDays: selectedDays);
  }

  void setMode(ReminderMode mode) {
    value = value.copyWith(mode: mode);
  }

  void setAnchorPrayer(String anchorPrayer) {
    value = value.copyWith(anchorPrayer: anchorPrayer);
  }

  void setOffsetMinutes(int offsetMinutes) {
    value = value.copyWith(offsetMinutes: offsetMinutes);
  }

  void setSaving(bool saving) {
    value = value.copyWith(saving: saving);
  }
}

String reminderPrayerChipLabel(BuildContext context, String key) {
  final l10n = AppLocalizations.of(context);
  return switch (key) {
    'fajr' => l10n.prayerFajr,
    'dhuhr' => l10n.prayerDhuhr,
    'asr' => l10n.prayerAsr,
    'maghrib' => l10n.prayerMaghrib,
    'isha' => l10n.prayerIsha,
    _ => key,
  };
}

String reminderWeekdayLabel(BuildContext context, int weekday) {
  final labels = MaterialLocalizations.of(context).narrowWeekdays;
  return labels[weekday % DateTime.daysPerWeek];
}
