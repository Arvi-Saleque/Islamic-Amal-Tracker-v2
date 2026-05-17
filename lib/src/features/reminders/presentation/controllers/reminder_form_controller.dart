import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../data/reminder_repository.dart';
import '../models/reminder_form_state.dart';
import '../models/reminder_mode.dart';

const reminderPrayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

class ReminderFormController extends ValueNotifier<ReminderFormState> {
  ReminderFormController({ReminderRule? reminder})
    : super(_initialState(reminder));

  static ReminderFormState _initialState(ReminderRule? reminder) {
    final mode = switch (reminder?.scheduleType) {
      'before_prayer' => ReminderMode.beforePrayer,
      'after_prayer' => ReminderMode.afterPrayer,
      _ => ReminderMode.fixedTime,
    };

    final selectedTime = reminder?.hour == null || reminder?.minute == null
        ? TimeOfDay.now()
        : TimeOfDay(hour: reminder!.hour!, minute: reminder.minute!);

    return ReminderFormState(
      selectedTime: selectedTime,
      selectedDays: decodeReminderDaysOfWeek(reminder?.daysOfWeek).toSet(),
      mode: mode,
      anchorPrayer: reminder?.anchorPrayer ?? 'fajr',
      offsetMinutes: reminder?.anchorOffset?.abs() ?? 15,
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
