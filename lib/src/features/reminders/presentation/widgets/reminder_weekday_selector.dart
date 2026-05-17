import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../controllers/reminder_form_controller.dart';

class ReminderWeekdaySelector extends StatelessWidget {
  const ReminderWeekdaySelector({
    required this.selectedDays,
    required this.accentColor,
    required this.onDaysChanged,
    super.key,
  });

  final Set<int> selectedDays;
  final Color accentColor;
  final ValueChanged<Set<int>> onDaysChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.repeatDays,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PremiumCategoryChip(
              label: l10n.everyDay,
              selected: selectedDays.isEmpty,
              onSelected: (_) => onDaysChanged(<int>{}),
              accent: accentColor,
            ),
            for (var day = DateTime.monday; day <= DateTime.sunday; day++)
              PremiumCategoryChip(
                label: reminderWeekdayLabel(context, day),
                selected: selectedDays.contains(day),
                accent: accentColor,
                onSelected: (selected) {
                  final next = Set<int>.of(selectedDays);
                  if (selected) {
                    next.add(day);
                  } else {
                    next.remove(day);
                  }
                  onDaysChanged(next);
                },
              ),
          ],
        ),
      ],
    );
  }
}
