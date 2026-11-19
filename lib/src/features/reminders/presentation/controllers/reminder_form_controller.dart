import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../data/reminder_repository.dart';
import '../models/reminder_form_state.dart';
import '../models/reminder_mode.dart';

const reminderPrayerKeys = [
  'fajr',
  'sunrise',
  'dhuhr',
  'asr',
  'maghrib',
  'isha',
];

class ReminderFormController extends ValueNotifier<ReminderFormState> {
  ReminderFormController({
    ReminderRule? reminder,
    String? targetId,
    String? initialScheduleType,
    int? initialHour,
    int? initialMinute,
    String? initialAnchorPrayer,
    int? initialOffsetMinutes,
    List<int>? initialWeekdays,
    DeliveryMode? initialDeliveryMode,
  }) : super(
         _initialState(
           reminder,
           targetId: targetId,
           initialScheduleType: initialScheduleType,
           initialHour: initialHour,
           initialMinute: initialMinute,
           initialAnchorPrayer: initialAnchorPrayer,
           initialOffsetMinutes: initialOffsetMinutes,
           initialWeekdays: initialWeekdays,
           initialDeliveryMode: initialDeliveryMode,
         ),
       );

  static ReminderFormState _initialState(
    ReminderRule? reminder, {
    String? targetId,
    String? initialScheduleType,
    int? initialHour,
    int? initialMinute,
    String? initialAnchorPrayer,
    int? initialOffsetMinutes,
    List<int>? initialWeekdays,
    DeliveryMode? initialDeliveryMode,
  }) {
    final effectiveTargetId = reminder?.targetId ?? targetId;

    // 1. Resolve schedule mode
    final schedType = reminder?.scheduleType ?? initialScheduleType;
    var mode = switch (schedType) {
      'before_prayer' => ReminderMode.beforePrayerStart,
      'after_prayer' => ReminderMode.afterPrayerStart,
      'before_prayer_start' => ReminderMode.beforePrayerStart,
      'after_prayer_start' => ReminderMode.afterPrayerStart,
      'before_prayer_end' => ReminderMode.beforePrayerEnd,
      'before_jamaah' => ReminderMode.beforeJamaah,
      'after_jamaah' => ReminderMode.afterJamaah,
      'fixed_time' => ReminderMode.fixedTime,
      _ => ReminderMode.fixedTime,
    };

    // Override defaults for specific targets if not already saved in DB
    if (reminder == null && effectiveTargetId != null) {
      if (effectiveTargetId == 'fajr' ||
          effectiveTargetId == 'asr' ||
          effectiveTargetId == 'maghrib' ||
          effectiveTargetId == 'isha' ||
          effectiveTargetId == 'evening_azkar') {
        mode = ReminderMode.afterPrayerStart;
      } else if (effectiveTargetId == 'morning_azkar') {
        mode = ReminderMode.beforePrayerStart;
      } else if (effectiveTargetId == 'dhuhr' ||
          effectiveTargetId == 'night_amal') {
        mode = ReminderMode.fixedTime;
      }
    }

    // 2. Resolve selected time
    int? hour = reminder?.hour;
    int? minute = reminder?.minute;
    if (hour == null && minute == null && reminder?.fixedTimeMinutes != null) {
      hour = reminder!.fixedTimeMinutes! ~/ 60;
      minute = reminder.fixedTimeMinutes! % 60;
    }

    if (hour == null && minute == null) {
      hour = initialHour;
      minute = initialMinute;
    }

    // Defaults for core fixed-time reminders if unset
    if (hour == null && minute == null && effectiveTargetId != null) {
      if (effectiveTargetId == 'dhuhr') {
        hour = 14;
        minute = 0;
      } else if (effectiveTargetId == 'night_amal') {
        hour = 22;
        minute = 0;
      }
    }

    final selectedTime = hour == null || minute == null
        ? TimeOfDay.now()
        : TimeOfDay(hour: hour, minute: minute);

    // 3. Resolve select weekdays
    final days = reminder != null
        ? decodeReminderDaysOfWeek(
            reminder.repeatDays ?? reminder.daysOfWeek,
          ).toSet()
        : (initialWeekdays != null ? initialWeekdays.toSet() : <int>{});

    // 4. Resolve anchor and offsets
    var anchor =
        reminder?.prayerName ??
        reminder?.anchorPrayer ??
        initialAnchorPrayer ??
        'fajr';
    var offset =
        reminder?.offsetMinutes?.abs() ??
        reminder?.anchorOffset?.abs() ??
        initialOffsetMinutes?.abs() ??
        15;

    // Apply exact defaults for core relative reminders if unset
    if (reminder == null && effectiveTargetId != null) {
      if (effectiveTargetId == 'fajr') {
        anchor = 'fajr';
        offset = 30;
      } else if (effectiveTargetId == 'asr') {
        anchor = 'asr';
        offset = 30;
      } else if (effectiveTargetId == 'maghrib') {
        anchor = 'maghrib';
        offset = 10;
      } else if (effectiveTargetId == 'isha') {
        anchor = 'isha';
        offset = 30;
      } else if (effectiveTargetId == 'morning_azkar') {
        anchor = 'sunrise';
        offset = 30;
      } else if (effectiveTargetId == 'evening_azkar') {
        anchor = 'maghrib';
        offset = 30;
      }
    }

    // 5. Resolve delivery mode, snooze, and the legacy persisted vibration flag.
    final deliveryMode = reminder == null
        ? (initialDeliveryMode ?? DeliveryMode.gentleBeep)
        : deliveryModeFromValue(reminder.deliveryMode);

    final snoozePolicy = SnoozePolicy.values.firstWhere(
      (e) => e.value == reminder?.snoozePolicy,
      orElse: () => SnoozePolicy.disabled,
    );

    final tone = ReminderTone.values.firstWhere(
      (e) => e.value == reminder?.tone,
      orElse: () => ReminderTone.defaultTone,
    );

    final vibrationEnabled = deliveryMode.isSilent
        ? false
        : (reminder?.vibrationEnabled ?? true);

    return ReminderFormState(
      selectedTime: selectedTime,
      selectedDays: days,
      mode: mode,
      anchorPrayer: anchor,
      offsetMinutes: offset,
      saving: false,
      deliveryMode: deliveryMode,
      snoozePolicy: snoozePolicy,
      tone: tone,
      vibrationEnabled: vibrationEnabled,
      missionType: deliveryMode.supportsMission ? reminder?.missionType : null,
      missionTarget: deliveryMode.supportsMission
          ? reminder?.missionTarget
          : null,
      missionDhikrText: deliveryMode.supportsMission
          ? reminder?.missionDhikrText
          : null,
    );
  }

  void setTime(TimeOfDay selectedTime) {
    value = value.copyWith(selectedTime: selectedTime);
  }

  void setDays(Set<int> selectedDays) {
    value = value.copyWith(selectedDays: selectedDays);
  }

  void setMode(ReminderMode mode) {
    value = value.copyWith(
      mode: mode,
      offsetMinutes: _offsetWithin(mode, value.anchorPrayer),
    );
  }

  void setAnchorPrayer(String anchorPrayer) {
    value = value.copyWith(
      anchorPrayer: anchorPrayer,
      offsetMinutes: _offsetWithin(value.mode, anchorPrayer),
    );
  }

  /// The offset, cut to what the slider allows for [mode] and [anchorPrayer]
  /// (four hours before Fajr fits Tahajjud, not Asr).
  int _offsetWithin(ReminderMode mode, String anchorPrayer) {
    final max = reminderOffsetSliderMax(mode, anchorPrayer, 0);
    return value.offsetMinutes > max ? max : value.offsetMinutes;
  }

  void setOffsetMinutes(int offsetMinutes) {
    value = value.copyWith(offsetMinutes: offsetMinutes);
  }

  void setDeliveryMode(DeliveryMode deliveryMode) {
    value = ReminderFormState(
      selectedTime: value.selectedTime,
      selectedDays: value.selectedDays,
      mode: value.mode,
      anchorPrayer: value.anchorPrayer,
      offsetMinutes: value.offsetMinutes,
      saving: value.saving,
      deliveryMode: deliveryMode,
      snoozePolicy: value.snoozePolicy,
      tone: value.tone,
      vibrationEnabled: deliveryMode.isSilent ? false : value.vibrationEnabled,
      missionType: deliveryMode.supportsMission ? value.missionType : null,
      missionTarget: deliveryMode.supportsMission ? value.missionTarget : null,
      missionDhikrText: deliveryMode.supportsMission
          ? value.missionDhikrText
          : null,
    );
  }

  void setSnoozePolicy(SnoozePolicy snoozePolicy) {
    value = value.copyWith(snoozePolicy: snoozePolicy);
  }

  void setSaving(bool saving) {
    value = value.copyWith(saving: saving);
  }

  void setTone(ReminderTone tone) {
    value = value.copyWith(tone: tone);
  }

  void setMissionType(String? missionType) {
    value = ReminderFormState(
      selectedTime: value.selectedTime,
      selectedDays: value.selectedDays,
      mode: value.mode,
      anchorPrayer: value.anchorPrayer,
      offsetMinutes: value.offsetMinutes,
      saving: value.saving,
      deliveryMode: value.deliveryMode,
      snoozePolicy: value.snoozePolicy,
      tone: value.tone,
      vibrationEnabled: value.vibrationEnabled,
      missionType: missionType,
      missionTarget: value.missionTarget,
      missionDhikrText: value.missionDhikrText,
    );
  }

  void setMissionTarget(int? missionTarget) {
    value = ReminderFormState(
      selectedTime: value.selectedTime,
      selectedDays: value.selectedDays,
      mode: value.mode,
      anchorPrayer: value.anchorPrayer,
      offsetMinutes: value.offsetMinutes,
      saving: value.saving,
      deliveryMode: value.deliveryMode,
      snoozePolicy: value.snoozePolicy,
      tone: value.tone,
      vibrationEnabled: value.vibrationEnabled,
      missionType: value.missionType,
      missionTarget: missionTarget,
      missionDhikrText: value.missionDhikrText,
    );
  }

  void setMissionDhikrText(String? missionDhikrText) {
    value = ReminderFormState(
      selectedTime: value.selectedTime,
      selectedDays: value.selectedDays,
      mode: value.mode,
      anchorPrayer: value.anchorPrayer,
      offsetMinutes: value.offsetMinutes,
      saving: value.saving,
      deliveryMode: value.deliveryMode,
      snoozePolicy: value.snoozePolicy,
      tone: value.tone,
      vibrationEnabled: value.vibrationEnabled,
      missionType: value.missionType,
      missionTarget: value.missionTarget,
      missionDhikrText: missionDhikrText,
    );
  }
}

String reminderPrayerChipLabel(BuildContext context, String key) {
  final l10n = AppLocalizations.of(context);
  return switch (key) {
    'fajr' => l10n.prayerFajr,
    'sunrise' => l10n.sunrise,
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
