import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/reminder_notification_service.dart';
import '../data/reminder_repository.dart';

class ReminderSheet extends ConsumerStatefulWidget {
  const ReminderSheet({
    required this.targetType,
    required this.targetId,
    required this.title,
    required this.accentColor,
    required this.icon,
    this.reminder,
    super.key,
  });

  final ReminderTargetType targetType;
  final String targetId;
  final String title;
  final Color accentColor;
  final IconData icon;
  final ReminderRule? reminder;

  @override
  ConsumerState<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends ConsumerState<ReminderSheet> {
  late TimeOfDay _selectedTime;
  final Set<int> _selectedDays = {};
  bool _saving = false;

  bool get _hasEnabledReminder => widget.reminder?.isEnabled ?? false;

  @override
  void initState() {
    super.initState();
    final reminder = widget.reminder;
    _selectedTime = reminder?.hour == null || reminder?.minute == null
        ? TimeOfDay.now()
        : TimeOfDay(hour: reminder!.hour!, minute: reminder.minute!);
    _selectedDays.addAll(decodeReminderDaysOfWeek(reminder?.daysOfWeek));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PremiumRoundIconBadge(
                  icon: widget.icon,
                  accent: widget.accentColor,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _hasEnabledReminder
                            ? l10n.editReminder
                            : l10n.addReminder,
                        style: textTheme.titleLarge?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        widget.title,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PremiumCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              onTap: _pickTime,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.schedule_rounded,
                  color: widget.accentColor,
                ),
                title: Text(l10n.reminderTime),
                subtitle: Text(_selectedTime.format(context)),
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
                  selected: _selectedDays.isEmpty,
                  onSelected: (_) => setState(_selectedDays.clear),
                  accent: widget.accentColor,
                ),
                for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                  PremiumCategoryChip(
                    label: _weekdayLabel(context, day),
                    selected: _selectedDays.contains(day),
                    accent: widget.accentColor,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedDays.add(day);
                        } else {
                          _selectedDays.remove(day);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_hasEnabledReminder) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _disableReminder,
                  icon: const Icon(Icons.notifications_off_outlined),
                  label: Text(l10n.removeReminder),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : Navigator.of(context).pop,
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _saveReminder,
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: Text(l10n.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (selected != null) {
      setState(() => _selectedTime = selected);
    }
  }

  Future<void> _saveReminder() async {
    setState(() => _saving = true);

    final service = ref.read(reminderNotificationServiceProvider);
    final permissionGranted = await service.requestNotificationPermission();
    if (!mounted) {
      return;
    }
    if (!permissionGranted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).reminderBlocked)),
      );
      return;
    }

    final rule = await ref
        .read(reminderRepositoryProvider)
        .saveFixedTimeReminder(
          targetType: widget.targetType,
          targetId: widget.targetId,
          title: widget.title,
          hour: _selectedTime.hour,
          minute: _selectedTime.minute,
          daysOfWeek: _selectedDays.toList(growable: false),
        );
    await service.scheduleReminder(rule);

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).reminderSaved)),
    );
    Navigator.of(context).pop();
  }

  Future<void> _disableReminder() async {
    setState(() => _saving = true);

    final reminder = widget.reminder;
    if (reminder != null) {
      await ref
          .read(reminderRepositoryProvider)
          .disableReminderForTarget(
            targetType: widget.targetType,
            targetId: widget.targetId,
          );
      await ref
          .read(reminderNotificationServiceProvider)
          .cancelReminder(reminder);
    }

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).reminderRemoved)),
    );
    Navigator.of(context).pop();
  }
}

String reminderSummary(BuildContext context, ReminderRule? reminder) {
  if (reminder == null || !reminder.isEnabled) {
    return '';
  }

  final hour = reminder.hour;
  final minute = reminder.minute;
  if (hour == null || minute == null) {
    return '';
  }

  final timeText = TimeOfDay(hour: hour, minute: minute).format(context);
  final days = decodeReminderDaysOfWeek(reminder.daysOfWeek);
  if (days.isEmpty) {
    return timeText;
  }

  final dayText = days.map((day) => _weekdayLabel(context, day)).join(', ');
  return '$timeText - $dayText';
}

String _weekdayLabel(BuildContext context, int weekday) {
  final labels = MaterialLocalizations.of(context).narrowWeekdays;
  return labels[weekday % DateTime.daysPerWeek];
}
