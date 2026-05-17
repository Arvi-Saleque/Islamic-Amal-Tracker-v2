import 'package:flutter/material.dart';

import 'reminder_mode.dart';

class ReminderFormState {
  const ReminderFormState({
    required this.selectedTime,
    required this.selectedDays,
    required this.mode,
    required this.anchorPrayer,
    required this.offsetMinutes,
    required this.saving,
  });

  final TimeOfDay selectedTime;
  final Set<int> selectedDays;
  final ReminderMode mode;
  final String anchorPrayer;
  final int offsetMinutes;
  final bool saving;

  ReminderFormState copyWith({
    TimeOfDay? selectedTime,
    Set<int>? selectedDays,
    ReminderMode? mode,
    String? anchorPrayer,
    int? offsetMinutes,
    bool? saving,
  }) {
    return ReminderFormState(
      selectedTime: selectedTime ?? this.selectedTime,
      selectedDays: selectedDays ?? this.selectedDays,
      mode: mode ?? this.mode,
      anchorPrayer: anchorPrayer ?? this.anchorPrayer,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
      saving: saving ?? this.saving,
    );
  }
}
