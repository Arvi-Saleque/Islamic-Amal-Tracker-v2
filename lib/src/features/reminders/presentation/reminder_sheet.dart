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
  late TimeOfDay _selectedTime;
  final Set<int> _selectedDays = {};
  late ReminderMode _mode;
  late String _anchorPrayer;
  late int _offsetMinutes;
  bool _saving = false;

  static const _prayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

  bool get _hasEnabledReminder => widget.reminder?.isEnabled ?? false;

  @override
  void initState() {
    super.initState();
    final reminder = widget.reminder;

    _mode = switch (reminder?.scheduleType) {
      'before_prayer' => ReminderMode.beforePrayer,
      'after_prayer' => ReminderMode.afterPrayer,
      _ => ReminderMode.fixedTime,
    };

    _selectedTime = reminder?.hour == null || reminder?.minute == null
        ? TimeOfDay.now()
        : TimeOfDay(hour: reminder!.hour!, minute: reminder.minute!);
    _selectedDays.addAll(decodeReminderDaysOfWeek(reminder?.daysOfWeek));
    _anchorPrayer = reminder?.anchorPrayer ?? 'fajr';
    _offsetMinutes = reminder?.anchorOffset?.abs() ?? 15;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
        child: Column(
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
                    ReminderDialogHeader(
                      icon: widget.icon,
                      accentColor: widget.accentColor,
                      title: widget.title,
                      hasEnabledReminder: _hasEnabledReminder,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ReminderModeSelector(
                      mode: _mode,
                      accentColor: widget.accentColor,
                      onChanged: (mode) => setState(() => _mode = mode),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (_mode == ReminderMode.fixedTime)
                      FixedTimeReminderControls(
                        selectedTime: _selectedTime,
                        selectedDays: _selectedDays,
                        accentColor: widget.accentColor,
                        onPickTime: _pickTime,
                        onDaysChanged: (days) {
                          setState(() {
                            _selectedDays
                              ..clear()
                              ..addAll(days);
                          });
                        },
                      )
                    else
                      PrayerRelativeReminderControls(
                        prayerKeys: _prayerKeys,
                        anchorPrayer: _anchorPrayer,
                        offsetMinutes: _offsetMinutes,
                        accentColor: widget.accentColor,
                        onAnchorChanged: (anchor) =>
                            setState(() => _anchorPrayer = anchor),
                        onOffsetChanged: (offset) =>
                            setState(() => _offsetMinutes = offset),
                      ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_hasEnabledReminder) ...[
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _saving ? null : _disableReminder,
                        icon: const Icon(Icons.notifications_off_outlined),
                        label: Text(l10n.removeReminder),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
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
    if (!mounted) return;
    if (!permissionGranted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).reminderBlocked)),
      );
      return;
    }

    if (_mode == ReminderMode.fixedTime) {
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
    } else {
      final scheduleType = _mode == ReminderMode.beforePrayer
          ? ReminderScheduleType.beforePrayer
          : ReminderScheduleType.afterPrayer;

      final rule = await ref
          .read(reminderRepositoryProvider)
          .savePrayerRelativeReminder(
            targetType: widget.targetType,
            targetId: widget.targetId,
            title: widget.title,
            scheduleType: scheduleType,
            anchorPrayer: _anchorPrayer,
            anchorOffset: _offsetMinutes,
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
    setState(() => _saving = true);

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
