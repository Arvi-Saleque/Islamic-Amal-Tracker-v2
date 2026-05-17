import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import 'reminder_time_picker_tile.dart';
import 'reminder_weekday_selector.dart';

class FixedTimeReminderSection extends StatelessWidget {
  const FixedTimeReminderSection({
    required this.selectedTime,
    required this.selectedDays,
    required this.accentColor,
    required this.onPickTime,
    required this.onDaysChanged,
    super.key,
  });

  final TimeOfDay selectedTime;
  final Set<int> selectedDays;
  final Color accentColor;
  final VoidCallback onPickTime;
  final ValueChanged<Set<int>> onDaysChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReminderTimePickerTile(
          selectedTime: selectedTime,
          accentColor: accentColor,
          onPickTime: onPickTime,
        ),
        const SizedBox(height: AppSpacing.md),
        ReminderWeekdaySelector(
          selectedDays: selectedDays,
          accentColor: accentColor,
          onDaysChanged: onDaysChanged,
        ),
      ],
    );
  }
}
