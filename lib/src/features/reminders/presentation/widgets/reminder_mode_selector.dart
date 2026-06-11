import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../models/reminder_mode.dart';

class ReminderModeSelector extends StatelessWidget {
  const ReminderModeSelector({
    required this.mode,
    required this.accentColor,
    required this.onChanged,
    super.key,
  });

  final ReminderMode mode;
  final Color accentColor;
  final ValueChanged<ReminderMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.reminderType,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PremiumCategoryChip(
              label: l10n.fixedTime,
              selected: mode == ReminderMode.fixedTime,
              accent: accentColor,
              onSelected: (_) => onChanged(ReminderMode.fixedTime),
            ),
            PremiumCategoryChip(
              label: l10n.beforePrayerStart,
              selected: mode == ReminderMode.beforePrayerStart,
              accent: accentColor,
              onSelected: (_) => onChanged(ReminderMode.beforePrayerStart),
            ),
            PremiumCategoryChip(
              label: l10n.afterPrayerStart,
              selected: mode == ReminderMode.afterPrayerStart,
              accent: accentColor,
              onSelected: (_) => onChanged(ReminderMode.afterPrayerStart),
            ),
            PremiumCategoryChip(
              label: l10n.beforePrayerEnd,
              selected: mode == ReminderMode.beforePrayerEnd,
              accent: accentColor,
              onSelected: (_) => onChanged(ReminderMode.beforePrayerEnd),
            ),
            PremiumCategoryChip(
              label: l10n.beforeJamaah,
              selected: mode == ReminderMode.beforeJamaah,
              accent: accentColor,
              onSelected: (_) => onChanged(ReminderMode.beforeJamaah),
            ),
            PremiumCategoryChip(
              label: l10n.afterJamaah,
              selected: mode == ReminderMode.afterJamaah,
              accent: accentColor,
              onSelected: (_) => onChanged(ReminderMode.afterJamaah),
            ),
          ],
        ),
      ],
    );
  }
}
