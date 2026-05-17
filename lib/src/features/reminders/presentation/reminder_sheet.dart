import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../prayer/data/prayer_notification_scheduler.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../data/reminder_notification_service.dart';
import '../data/reminder_repository.dart';
import 'controllers/reminder_form_controller.dart';
import 'models/reminder_mode.dart';
import 'widgets/reminder_sheet_sections.dart';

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
  late final ReminderFormController _formController;

  bool get _hasEnabledReminder => widget.reminder?.isEnabled ?? false;

  @override
  void initState() {
    super.initState();
    _formController = ReminderFormController(reminder: widget.reminder);
  }

  @override
  void dispose() {
    _formController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
      ),
      backgroundColor: tokens.bottomSheetBackground,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
          maxWidth: 480,
        ),
        child: ValueListenableBuilder(
          valueListenable: _formController,
          builder: (context, form, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      0,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ReminderSheetHeader(
                          icon: widget.icon,
                          accentColor: widget.accentColor,
                          title: widget.title,
                          hasEnabledReminder: _hasEnabledReminder,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        ReminderModeSelector(
                          mode: form.mode,
                          accentColor: widget.accentColor,
                          onChanged: _formController.setMode,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (form.mode == ReminderMode.fixedTime)
                          FixedTimeReminderSection(
                            selectedTime: form.selectedTime,
                            selectedDays: form.selectedDays,
                            accentColor: widget.accentColor,
                            onPickTime: _pickTime,
                            onDaysChanged: _formController.setDays,
                          )
                        else
                          PrayerRelativeReminderSection(
                            prayerKeys: reminderPrayerKeys,
                            anchorPrayer: form.anchorPrayer,
                            offsetMinutes: form.offsetMinutes,
                            accentColor: widget.accentColor,
                            onAnchorChanged: _formController.setAnchorPrayer,
                            onOffsetChanged: _formController.setOffsetMinutes,
                          ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  ),
                ),
                ReminderActionButtons(
                  saving: form.saving,
                  hasEnabledReminder: _hasEnabledReminder,
                  onSave: _saveReminder,
                  onDelete: _disableReminder,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _formController.value.selectedTime,
    );
    if (selected != null) {
      _formController.setTime(selected);
    }
  }

  Future<void> _saveReminder() async {
    _formController.setSaving(true);

    final service = ref.read(reminderNotificationServiceProvider);
    final permissionGranted = await service.requestNotificationPermission();
    if (!mounted) return;
    if (!permissionGranted) {
      _formController.setSaving(false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).reminderBlocked)),
      );
      return;
    }

    final form = _formController.value;
    if (form.mode == ReminderMode.fixedTime) {
      final rule = await ref
          .read(reminderRepositoryProvider)
          .saveFixedTimeReminder(
            targetType: widget.targetType,
            targetId: widget.targetId,
            title: widget.title,
            hour: form.selectedTime.hour,
            minute: form.selectedTime.minute,
            daysOfWeek: form.selectedDays.toList(growable: false),
          );
      await service.scheduleReminder(rule);
    } else {
      final scheduleType = form.mode == ReminderMode.beforePrayer
          ? ReminderScheduleType.beforePrayer
          : ReminderScheduleType.afterPrayer;

      final rule = await ref
          .read(reminderRepositoryProvider)
          .savePrayerRelativeReminder(
            targetType: widget.targetType,
            targetId: widget.targetId,
            title: widget.title,
            scheduleType: scheduleType,
            anchorPrayer: form.anchorPrayer,
            anchorOffset: form.offsetMinutes,
          );

      try {
        final settings = await ref.read(prayerTimeSettingsProvider.future);
        if (settings.hasLocation) {
          await ref
              .read(prayerNotificationSchedulerProvider)
              .scheduleRuleForDays(rule, settings);
        }
      } catch (_) {
        // Best-effort scheduling; the rolling window will retry later.
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).reminderSaved)),
    );
    Navigator.of(context).pop();
  }

  Future<void> _disableReminder() async {
    _formController.setSaving(true);

    final reminder = widget.reminder;
    if (reminder != null) {
      await ref
          .read(reminderRepositoryProvider)
          .disableReminderForTarget(
            targetType: widget.targetType,
            targetId: widget.targetId,
          );

      final st = reminder.scheduleType;
      if (st == ReminderScheduleType.beforePrayer.value ||
          st == ReminderScheduleType.afterPrayer.value) {
        await ref
            .read(prayerNotificationSchedulerProvider)
            .cancelPrayerRelativeRuleForDays(reminder.id);
      } else {
        await ref
            .read(reminderNotificationServiceProvider)
            .cancelReminder(reminder);
      }
    }

    if (!mounted) return;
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

  final st = reminder.scheduleType;
  if (st == ReminderScheduleType.beforePrayer.value ||
      st == ReminderScheduleType.afterPrayer.value) {
    final anchor = reminder.anchorPrayer;
    if (anchor == null) return '';
    final label = prayerLabel(anchor);
    final offset = reminder.anchorOffset;
    if (offset == null || offset == 0) return label;
    final direction = st == ReminderScheduleType.beforePrayer.value
        ? 'before'
        : 'after';
    return '$offset min $direction $label';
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

  final dayText = days
      .map((day) => reminderWeekdayLabel(context, day))
      .join(', ');
  return '$timeText - $dayText';
}
