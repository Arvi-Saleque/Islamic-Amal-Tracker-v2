import 'package:flutter/material.dart';
import '../../../../core/database/database_enums.dart';
import 'reminder_mode.dart';

class ReminderFormState {
  const ReminderFormState({
    required this.selectedTime,
    required this.selectedDays,
    required this.mode,
    required this.anchorPrayer,
    required this.offsetMinutes,
    required this.saving,
    required this.deliveryMode,
    required this.snoozePolicy,
    required this.tone,
    required this.vibrationEnabled,
    this.missionType,
    this.missionTarget,
    this.missionDhikrText,
  });

  final TimeOfDay selectedTime;
  final Set<int> selectedDays;
  final ReminderMode mode;
  final String anchorPrayer;
  final int offsetMinutes;
  final bool saving;
  final DeliveryMode deliveryMode;
  final SnoozePolicy snoozePolicy;
  final ReminderTone tone;
  // Android 8+ controls notification vibration at channel level. This legacy
  // field remains persisted for backward compatibility and must not be exposed
  // as reliable per-reminder vibration control for beep notifications.
  final bool vibrationEnabled;
  final String? missionType;
  final int? missionTarget;
  final String? missionDhikrText;

  ReminderFormState copyWith({
    TimeOfDay? selectedTime,
    Set<int>? selectedDays,
    ReminderMode? mode,
    String? anchorPrayer,
    int? offsetMinutes,
    bool? saving,
    DeliveryMode? deliveryMode,
    SnoozePolicy? snoozePolicy,
    ReminderTone? tone,
    bool? vibrationEnabled,
    String? missionType,
    int? missionTarget,
    String? missionDhikrText,
  }) {
    return ReminderFormState(
      selectedTime: selectedTime ?? this.selectedTime,
      selectedDays: selectedDays ?? this.selectedDays,
      mode: mode ?? this.mode,
      anchorPrayer: anchorPrayer ?? this.anchorPrayer,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
      saving: saving ?? this.saving,
      deliveryMode: deliveryMode ?? this.deliveryMode,
      snoozePolicy: snoozePolicy ?? this.snoozePolicy,
      tone: tone ?? this.tone,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      missionType: missionType ?? this.missionType,
      missionTarget: missionTarget ?? this.missionTarget,
      missionDhikrText: missionDhikrText ?? this.missionDhikrText,
    );
  }
}
