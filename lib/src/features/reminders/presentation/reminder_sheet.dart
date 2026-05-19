import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import 'controllers/reminder_form_controller.dart';
import 'controllers/reminder_sheet_submit_controller.dart';
import 'models/reminder_mode.dart';
import 'widgets/reminder_schedule_helpers.dart';
import 'widgets/reminder_sheet_sections.dart';

class ReminderSheet extends ConsumerStatefulWidget {
  const ReminderSheet({
    required this.targetType,
    required this.targetId,
    required this.title,
    required this.accentColor,
    required this.icon,
    this.note,
    this.categoryId,
    this.reminder,
    this.initialScheduleType,
    this.initialHour,
    this.initialMinute,
    this.initialPrayerAnchor,
    this.initialOffsetMinutes,
    this.initialWeekdays,
    super.key,
  });

  final ReminderTargetType targetType;
  final String targetId;
  final String title;
  final Color accentColor;
  final IconData icon;
  final String? note;
  final String? categoryId;
  final ReminderRule? reminder;
  final String? initialScheduleType;
  final int? initialHour;
  final int? initialMinute;
  final String? initialPrayerAnchor;
  final int? initialOffsetMinutes;
  final List<int>? initialWeekdays;

  @override
  ConsumerState<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends ConsumerState<ReminderSheet> {
  late final ReminderFormController _formController;

  bool get _hasEnabledReminder => widget.reminder?.isEnabled ?? false;

  @override
  void initState() {
    super.initState();
    _formController = ReminderFormController(
      reminder: widget.reminder,
      initialScheduleType: widget.initialScheduleType,
      initialHour: widget.initialHour,
      initialMinute: widget.initialMinute,
      initialAnchorPrayer: widget.initialPrayerAnchor,
      initialOffsetMinutes: widget.initialOffsetMinutes,
      initialWeekdays: widget.initialWeekdays,
    );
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
                            mode: form.mode,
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
    final result = await ReminderSheetSubmitController(ref).save(
      form: _formController.value,
      targetType: widget.targetType,
      targetId: widget.targetId,
      title: widget.title,
      note: widget.note ?? widget.reminder?.note,
      categoryId: widget.categoryId ?? widget.reminder?.categoryId,
    );
    if (!mounted) return;
    if (result == ReminderSubmitResult.permissionDenied) {
      _formController.setSaving(false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).reminderBlocked)),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).reminderSaved)),
    );
    Navigator.of(context).pop();
  }

  Future<void> _disableReminder() async {
    _formController.setSaving(true);
    final reminder = widget.reminder;
    if (reminder != null) {
      await ReminderSheetSubmitController(ref).disable(
        reminder: reminder,
        targetType: widget.targetType,
        targetId: widget.targetId,
      );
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
  return formatReminderFullScheduleSummary(context, reminder);
}
