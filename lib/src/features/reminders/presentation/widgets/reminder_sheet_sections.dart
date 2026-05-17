import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../models/reminder_mode.dart';

class ReminderDialogHeader extends StatelessWidget {
  const ReminderDialogHeader({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.hasEnabledReminder,
    super.key,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final bool hasEnabledReminder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        PremiumRoundIconBadge(icon: icon, accent: accentColor),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hasEnabledReminder ? l10n.editReminder : l10n.addReminder,
                style: textTheme.titleLarge?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                title,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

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
            fontWeight: FontWeight.w800,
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
              label: l10n.beforePrayer,
              selected: mode == ReminderMode.beforePrayer,
              accent: accentColor,
              onSelected: (_) => onChanged(ReminderMode.beforePrayer),
            ),
            PremiumCategoryChip(
              label: l10n.afterPrayer,
              selected: mode == ReminderMode.afterPrayer,
              accent: accentColor,
              onSelected: (_) => onChanged(ReminderMode.afterPrayer),
            ),
          ],
        ),
      ],
    );
  }
}

class FixedTimeReminderControls extends StatelessWidget {
  const FixedTimeReminderControls({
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
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PremiumCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          onTap: onPickTime,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.schedule_rounded, color: accentColor),
            title: Text(l10n.reminderTime),
            subtitle: Text(selectedTime.format(context)),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: tokens.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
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

class PrayerRelativeReminderControls extends StatelessWidget {
  const PrayerRelativeReminderControls({
    required this.prayerKeys,
    required this.anchorPrayer,
    required this.offsetMinutes,
    required this.accentColor,
    required this.onAnchorChanged,
    required this.onOffsetChanged,
    super.key,
  });

  final List<String> prayerKeys;
  final String anchorPrayer;
  final int offsetMinutes;
  final Color accentColor;
  final ValueChanged<String> onAnchorChanged;
  final ValueChanged<int> onOffsetChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.prayerAnchor,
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
            for (final key in prayerKeys)
              PremiumCategoryChip(
                label: reminderPrayerChipLabel(context, key),
                selected: anchorPrayer == key,
                accent: accentColor,
                onSelected: (_) => onAnchorChanged(key),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.offsetMinutes(offsetMinutes),
                style: textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        Slider(
          value: offsetMinutes.toDouble(),
          min: 0,
          max: 60,
          divisions: 12,
          label: l10n.offsetMinutes(offsetMinutes),
          activeColor: accentColor,
          onChanged: (value) => onOffsetChanged(value.round()),
        ),
      ],
    );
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
