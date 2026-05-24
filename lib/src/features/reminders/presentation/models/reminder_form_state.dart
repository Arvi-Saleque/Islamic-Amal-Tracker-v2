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
    required this.vibrationEnabled,
  });

  final TimeOfDay selectedTime;
  final Set<int> selectedDays;
  final ReminderMode mode;
  final String anchorPrayer;
  final int offsetMinutes;
  final bool saving;
  final DeliveryMode deliveryMode;
  final SnoozePolicy snoozePolicy;
  final bool vibrationEnabled;

  ReminderFormState copyWith({
    TimeOfDay? selectedTime,
    Set<int>? selectedDays,
    ReminderMode? mode,
    String? anchorPrayer,
    int? offsetMinutes,
    bool? saving,
    DeliveryMode? deliveryMode,
    SnoozePolicy? snoozePolicy,
    bool? vibrationEnabled,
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
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
    );
  }
}
