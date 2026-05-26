import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/time_picker/app_time_picker.dart';
import '../../settings/presentation/strong_alarm_readiness_screen.dart';
import 'controllers/reminder_form_controller.dart';
import 'controllers/reminder_sheet_submit_controller.dart';
import 'models/reminder_mode.dart';
import 'widgets/strong_alarm_readiness_card.dart';
import 'widgets/reminder_schedule_helpers.dart';
import 'widgets/reminder_sheet_sections.dart';
import '../application/strong_alarm_readiness_controller.dart';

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
  bool get _isCore => widget.reminder?.isCore ?? false;

  @override
  void initState() {
    super.initState();
    _formController = ReminderFormController(
      reminder: widget.reminder,
      targetId: widget.targetId,
      initialScheduleType: widget.initialScheduleType,
      initialHour: widget.initialHour,
      initialMinute: widget.initialMinute,
      initialAnchorPrayer: widget.initialPrayerAnchor,
      initialOffsetMinutes: widget.initialOffsetMinutes,
      initialWeekdays: widget.initialWeekdays,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(strongAlarmReadinessProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _formController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    ref.watch(strongAlarmReadinessProvider);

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
                        const SizedBox(height: AppSpacing.lg),
                        // Delivery Mode Selector
                        Text(
                          l10n.deliveryMode,
                          style: TextStyle(
                            color: tokens.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDeliveryChip(
                                label: l10n.silentLabel,
                                icon: Icons.notifications_off_rounded,
                                selected:
                                    form.deliveryMode ==
                                    DeliveryMode.silentNotification,
                                activeColor: tokens.primaryAccent,
                                onTap: () => _formController.setDeliveryMode(
                                  DeliveryMode.silentNotification,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: _buildDeliveryChip(
                                label: l10n.beepLabel,
                                icon: Icons.notifications_active_rounded,
                                selected:
                                    form.deliveryMode ==
                                    DeliveryMode.gentleBeep,
                                activeColor: tokens.primaryAccent,
                                onTap: () => _formController.setDeliveryMode(
                                  DeliveryMode.gentleBeep,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: _buildDeliveryChip(
                                label: l10n.alarmLabel,
                                icon: Icons.alarm_rounded,
                                selected:
                                    form.deliveryMode ==
                                    DeliveryMode.strongAlarm,
                                activeColor: tokens.dangerColor,
                                onTap: () => _formController.setDeliveryMode(
                                  DeliveryMode.strongAlarm,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Align(
                            key: ValueKey<DeliveryMode>(form.deliveryMode),
                            alignment: Alignment.centerLeft,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  form.deliveryMode ==
                                          DeliveryMode.silentNotification
                                      ? Icons.notifications_off_rounded
                                      : (form.deliveryMode ==
                                                DeliveryMode.gentleBeep
                                            ? Icons.notifications_active_rounded
                                            : Icons.alarm_rounded),
                                  size: 14,
                                  color:
                                      form.deliveryMode ==
                                          DeliveryMode.strongAlarm
                                      ? tokens.dangerColor
                                      : tokens.primaryAccent,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Text(
                                    switch (form.deliveryMode) {
                                      DeliveryMode.silentNotification =>
                                        l10n.silentDesc,
                                      DeliveryMode.gentleBeep => l10n.beepDesc,
                                      DeliveryMode.strongAlarm =>
                                        l10n.alarmDesc,
                                    },
                                    style: TextStyle(
                                      color: tokens.textSecondary,
                                      fontSize: 12,
                                      height: 1.3,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (form.deliveryMode == DeliveryMode.strongAlarm) ...[
                          StrongAlarmReadinessCard(
                            compact: true,
                            onOpenSettings: _openStrongAlarmReliability,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                    ),
                  ),
                ),
                ReminderActionButtons(
                  saving: form.saving,
                  hasEnabledReminder: _hasEnabledReminder && !_isCore,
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
    final l10n = AppLocalizations.of(context);
    final selected = await AppTimePicker.show(
      context: context,
      initialTime: _formController.value.selectedTime,
      title: l10n.timePicker_selectTime,
    );
    if (selected == null) return;

    _formController.setTime(selected);
  }

  void _openStrongAlarmReliability() {
    final tokens = context.tokens;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.92,
        child: ClipRRect(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(tokens.panelRadius),
          ),
          child: const StrongAlarmReadinessScreen(),
        ),
      ),
    );
  }

  Future<void> _saveReminder() async {
    if (_formController.value.deliveryMode == DeliveryMode.strongAlarm) {
      final controller = ref.read(strongAlarmReadinessProvider.notifier);
      await controller.refresh();
      final readiness = ref.read(strongAlarmReadinessProvider).asData?.value;
      if (readiness == null || !readiness.requiredReady) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).strongAlarm_setupNeeded),
          ),
        );
        return;
      }
      final shouldContinue = await _confirmRecommendedReliabilityIfNeeded(
        readiness,
      );
      if (!shouldContinue) return;
    }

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

  Future<bool> _confirmRecommendedReliabilityIfNeeded(
    StrongAlarmReadiness readiness,
  ) async {
    final preferences = ref
        .read(strongAlarmReliabilityPreferencesProvider)
        .asData
        ?.value;
    if (preferences == null || !preferences.strictReliabilityWarnings) {
      return true;
    }

    final batteryNeedsAttention =
        preferences.showBatteryOptimizationGuidance &&
        !readiness.batteryOptimizationIgnored;
    final autoStartNeedsAttention = preferences.showAutoStartGuidance;
    if (!batteryNeedsAttention && !autoStartNeedsAttention) {
      return true;
    }

    final l10n = AppLocalizations.of(context);
    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.strongAlarm_r9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8),
        content: Text(l10n.strongAlarm_recommendedSettingsMissingDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('fix'),
            child: Text(l10n.strongAlarm_fixSettings),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('save'),
            child: Text(l10n.strongAlarm_saveAnyway),
          ),
        ],
      ),
    );
    if (action == 'save') {
      return true;
    }
    if (action == 'fix' && mounted) {
      _openStrongAlarmReliability();
    }
    return false;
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

  Widget _buildDeliveryChip({
    required String label,
    required IconData icon,
    required bool selected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            color: selected
                ? activeColor.withValues(alpha: isDark ? 0.15 : 0.08)
                : tokens.cardBackgroundSoft,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: selected
                  ? activeColor
                  : tokens.borderColor.withValues(alpha: 0.18),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? activeColor : tokens.textMuted,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: selected ? tokens.textPrimary : tokens.textSecondary,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String reminderSummary(BuildContext context, ReminderRule? reminder) {
  if (reminder == null || !reminder.isEnabled) {
    return '';
  }
  return formatReminderFullScheduleSummary(context, reminder);
}
