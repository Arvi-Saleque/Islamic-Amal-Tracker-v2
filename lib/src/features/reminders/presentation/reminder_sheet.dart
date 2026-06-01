import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import 'controllers/reminder_form_controller.dart';
import 'controllers/reminder_sheet_submit_controller.dart';
import 'models/reminder_mode.dart';
import 'models/reminder_form_state.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'widgets/reminder_schedule_helpers.dart';
import 'widgets/reminder_time_preview.dart';
import 'widgets/reminder_weekday_selector.dart';
import 'widgets/reminder_reliability_card.dart';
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
    this.initialDeliveryMode,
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
  final DeliveryMode? initialDeliveryMode;

  @override
  ConsumerState<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends ConsumerState<ReminderSheet> {
  late final ReminderFormController _formController;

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
      initialDeliveryMode: widget.initialDeliveryMode,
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
    final readinessAsync = ref.watch(strongAlarmReadinessProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
      ),
      backgroundColor: tokens.bottomSheetBackground,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          maxWidth: 480,
        ),
        child: ValueListenableBuilder(
          valueListenable: _formController,
          builder: (context, form, _) {
            // Determine active reminder type from form state
            final isPrayerMode = form.mode != ReminderMode.fixedTime;
            final isWeekly =
                form.mode == ReminderMode.fixedTime &&
                form.selectedDays.isNotEmpty &&
                form.selectedDays.length < 7;

            String currentType = 'daily';
            if (isPrayerMode) {
              currentType = 'prayer';
            } else if (isWeekly) {
              currentType = 'weekly';
            }

            final isEditing = widget.reminder != null;

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header (Edit vs Create Title)
                _buildHeader(l10n, tokens),

                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // STEP 1: REMINDER TYPE
                        _buildStepHeader(
                          context,
                          1,
                          l10n.step1TargetType,
                          tokens,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            _buildTypeChip(
                              label: l10n.typePrayer,
                              selected: currentType == 'prayer',
                              icon: Icons.mosque_rounded,
                              accent: tokens.prayer,
                              onTap: () {
                                _formController.setMode(
                                  ReminderMode.beforePrayerStart,
                                );
                              },
                              isEditing: isEditing,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            _buildTypeChip(
                              label: l10n.remindersDailyReminderTitle,
                              selected: currentType == 'daily',
                              icon: Icons.schedule_rounded,
                              accent: tokens.amal,
                              onTap: () {
                                _formController.setMode(ReminderMode.fixedTime);
                                _formController.setDays(const {});
                              },
                              isEditing: isEditing,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            _buildTypeChip(
                              label: l10n.remindersWeeklyReminderTitle,
                              selected: currentType == 'weekly',
                              icon: Icons.calendar_month_rounded,
                              accent: tokens.dua,
                              onTap: () {
                                _formController.setMode(ReminderMode.fixedTime);
                                _formController.setDays({DateTime.friday});
                              },
                              isEditing: isEditing,
                            ),
                          ],
                        ),
                        if (isEditing) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              Icon(
                                Icons.lock_rounded,
                                color: tokens.textMuted,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  l10n.reminderTypeLockedMessage,
                                  style: TextStyle(
                                    color: tokens.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),

                        // STEP 2: TIMING
                        _buildStepHeader(
                          context,
                          2,
                          l10n.continueToSchedule,
                          tokens,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: tokens.cardBackground,
                            borderRadius: BorderRadius.circular(
                              tokens.cardRadius,
                            ),
                            border: Border.all(
                              color: tokens.borderColor.withValues(alpha: 0.15),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isPrayerMode) ...[
                                // Select Prayer Anchor
                                Text(
                                  l10n.step2SelectTarget,
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: reminderPrayerKeys.map((pKey) {
                                    final selected = form.anchorPrayer == pKey;
                                    return ChoiceChip(
                                      label: Text(
                                        reminderPrayerChipLabel(context, pKey),
                                      ),
                                      selected: selected,
                                      selectedColor: widget.accentColor
                                          .withValues(
                                            alpha: isDark ? 0.25 : 0.12,
                                          ),
                                      labelStyle: TextStyle(
                                        color: selected
                                            ? widget.accentColor
                                            : tokens.textSecondary,
                                        fontSize: 12,
                                        fontWeight: selected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                      onSelected: (_) =>
                                          _formController.setAnchorPrayer(pKey),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: AppSpacing.md),

                                // Prayer Relative Trigger Mode
                                Text(
                                  l10n.reminderPrayerTimingTitle,
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                DropdownButtonFormField<ReminderMode>(
                                  initialValue: form.mode,
                                  dropdownColor: tokens.cardBackground,
                                  decoration: InputDecoration(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: tokens.borderColor.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                  ),
                                  items: [
                                    DropdownMenuItem(
                                      value: ReminderMode.beforePrayerStart,
                                      child: Text(
                                        l10n.beforePrayerStart,
                                        style: TextStyle(
                                          color: tokens.textPrimary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: ReminderMode.afterPrayerStart,
                                      child: Text(
                                        l10n.afterPrayerStart,
                                        style: TextStyle(
                                          color: tokens.textPrimary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: ReminderMode.beforePrayerEnd,
                                      child: Text(
                                        l10n.beforePrayerEnd,
                                        style: TextStyle(
                                          color: tokens.textPrimary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: ReminderMode.beforeJamaah,
                                      child: Text(
                                        l10n.beforeJamaah,
                                        style: TextStyle(
                                          color: tokens.textPrimary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: ReminderMode.afterJamaah,
                                      child: Text(
                                        l10n.afterJamaah,
                                        style: TextStyle(
                                          color: tokens.textPrimary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      _formController.setMode(val);
                                    }
                                  },
                                ),
                                const SizedBox(height: AppSpacing.md),

                                // Offset Slider Picker
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      l10n.reminderOffsetMinutesTitle,
                                      style: TextStyle(
                                        color: tokens.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '${form.offsetMinutes} ${l10n.minuteShort}',
                                      style: TextStyle(
                                        color: widget.accentColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                Slider.adaptive(
                                  value: form.offsetMinutes.toDouble(),
                                  min: 0,
                                  max: 60,
                                  divisions: 12,
                                  activeColor: widget.accentColor,
                                  onChanged: (val) => _formController
                                      .setOffsetMinutes(val.toInt()),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                PrayerRelativeTimePreview(
                                  mode: form.mode,
                                  anchorPrayer: form.anchorPrayer,
                                  offsetMinutes: form.offsetMinutes,
                                  ruleDefinition: formatFormScheduleSummary(
                                    context,
                                    form,
                                  ),
                                  accentColor: widget.accentColor,
                                ),
                              ] else ...[
                                // Time display triggering picker
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      l10n.step2SelectTarget,
                                      style: TextStyle(
                                        color: tokens.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    InkWell(
                                      onTap: _pickTime,
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: tokens.cardBackgroundSoft,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: tokens.borderColor
                                                .withValues(alpha: 0.15),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.access_time_filled_rounded,
                                              color: widget.accentColor,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              form.selectedTime.format(context),
                                              style: TextStyle(
                                                color: tokens.textPrimary,
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                FixedReminderTimePreview(
                                  selectedTime: form.selectedTime,
                                  selectedDays: form.selectedDays,
                                  accentColor: widget.accentColor,
                                ),

                                if (isWeekly) ...[
                                  const SizedBox(height: AppSpacing.md),
                                  Text(
                                    l10n.remindersWeeklyReminderSubtitle,
                                    style: TextStyle(
                                      color: tokens.textSecondary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  ReminderWeekdaySelector(
                                    selectedDays: form.selectedDays,
                                    accentColor: widget.accentColor,
                                    onDaysChanged: _formController.setDays,
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // STEP 3: ALERT STYLE
                        _buildStepHeader(context, 3, l10n.deliveryMode, tokens),
                        const SizedBox(height: AppSpacing.sm),
                        _buildAlertStyleCard(
                          title: l10n.reminderDeliverySilentTitle,
                          desc: l10n.reminderDeliverySilentDescription,
                          icon: Icons.notifications_off_rounded,
                          selected:
                              form.deliveryMode ==
                              DeliveryMode.silentNotification,
                          accentColor: tokens.textSecondary,
                          tokens: tokens,
                          onTap: () => _formController.setDeliveryMode(
                            DeliveryMode.silentNotification,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _buildAlertStyleCard(
                          title: l10n.reminderDeliveryGentleTitle,
                          desc: l10n.reminderDeliveryGentleDescription,
                          icon: Icons.notifications_active_rounded,
                          selected:
                              form.deliveryMode == DeliveryMode.gentleBeep,
                          accentColor: tokens.primaryAccent,
                          tokens: tokens,
                          onTap: () => _formController.setDeliveryMode(
                            DeliveryMode.gentleBeep,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _buildAlertStyleCard(
                          title: l10n.reminderDeliveryStrongTitle,
                          desc: l10n.reminderDeliveryStrongDescription,
                          icon: Icons.alarm_rounded,
                          selected:
                              form.deliveryMode == DeliveryMode.strongAlarm,
                          accentColor: tokens.dangerColor,
                          tokens: tokens,
                          onTap: () => _formController.setDeliveryMode(
                            DeliveryMode.strongAlarm,
                          ),
                        ),

                        // Reliability Row Warnings for Strong Alarm
                        if (form.deliveryMode == DeliveryMode.strongAlarm) ...[
                          const SizedBox(height: AppSpacing.sm),
                          readinessAsync.when(
                            data: (readiness) {
                              if (!readiness.requiredReady) {
                                return InkWell(
                                  onTap: _openStrongAlarmReliability,
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: tokens.dangerColor.withValues(
                                        alpha: 0.08,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: tokens.dangerColor.withValues(
                                          alpha: 0.22,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.warning_amber_rounded,
                                          color: tokens.dangerColor,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            l10n.reminderStrongReliabilityWarning,
                                            style: TextStyle(
                                              color: tokens.textPrimary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          l10n.reminderReviewReliability,
                                          style: TextStyle(
                                            color: tokens.dangerColor,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                            loading: () => const SizedBox.shrink(),
                            error: (e, stack) => const SizedBox.shrink(),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),

                        // STEP 4: SNOOZE (Render only for Strong Alarm)
                        if (form.deliveryMode == DeliveryMode.strongAlarm) ...[
                          _buildStepHeader(
                            context,
                            4,
                            l10n.remindLater,
                            tokens,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.cardBackground,
                              borderRadius: BorderRadius.circular(
                                tokens.cardRadius,
                              ),
                              border: Border.all(
                                color: tokens.borderColor.withValues(
                                  alpha: 0.15,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  l10n.reminderSnoozeDurationTitle,
                                  style: TextStyle(
                                    color: tokens.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Row(
                                  children: [
                                    _buildSnoozeButton(
                                      '5 ${l10n.minuteShort}',
                                      form.snoozePolicy ==
                                          SnoozePolicy.fiveMinutes,
                                      () {
                                        _formController.setSnoozePolicy(
                                          SnoozePolicy.fiveMinutes,
                                        );
                                      },
                                      tokens,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    _buildSnoozeButton(
                                      '10 ${l10n.minuteShort}',
                                      form.snoozePolicy ==
                                          SnoozePolicy.tenMinutes,
                                      () {
                                        _formController.setSnoozePolicy(
                                          SnoozePolicy.tenMinutes,
                                        );
                                      },
                                      tokens,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    _buildSnoozeButton(
                                      l10n.none,
                                      form.snoozePolicy ==
                                          SnoozePolicy.disabled,
                                      () {
                                        _formController.setSnoozePolicy(
                                          SnoozePolicy.disabled,
                                        );
                                      },
                                      tokens,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],

                        // STEP 5: PREVIEW
                        _buildStepHeader(
                          context,
                          form.deliveryMode == DeliveryMode.strongAlarm ? 5 : 4,
                          l10n.reminderPreviewTitle,
                          tokens,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _buildPreviewTicket(context, form, tokens),
                        const SizedBox(height: AppSpacing.xl),
                      ],
                    ),
                  ),
                ),

                // Save / Delete Buttons
                _buildActionButtons(l10n, tokens, form.saving),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n, AppThemeTokens tokens) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: tokens.borderColor.withValues(alpha: 0.15)),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: widget.accentColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(widget.icon, color: widget.accentColor, size: 20),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              widget.reminder == null
                  ? l10n.reminderCreateTitle
                  : l10n.reminderEditTitle,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, color: tokens.textMuted),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildStepHeader(
    BuildContext context,
    int stepNum,
    String title,
    AppThemeTokens tokens,
  ) {
    return Row(
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: widget.accentColor.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              stepNum.toString(),
              style: TextStyle(
                color: widget.accentColor,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: tokens.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildTypeChip({
    required String label,
    required bool selected,
    required IconData icon,
    required Color accent,
    required VoidCallback onTap,
    bool isEditing = false,
  }) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final disabled = isEditing && !selected;
    final activeColor = disabled
        ? tokens.textMuted.withValues(alpha: 0.3)
        : accent;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isEditing ? null : onTap,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            decoration: BoxDecoration(
              color: selected
                  ? activeColor.withValues(alpha: isDark ? 0.15 : 0.08)
                  : tokens.cardBackground,
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              border: Border.all(
                color: selected
                    ? activeColor
                    : tokens.borderColor.withValues(alpha: 0.15),
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  color: selected
                      ? activeColor
                      : (disabled ? tokens.borderColor : tokens.textMuted),
                  size: 18,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? tokens.textPrimary
                        : (disabled
                              ? tokens.borderColor
                              : tokens.textSecondary),
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAlertStyleCard({
    required String title,
    required String desc,
    required IconData icon,
    required bool selected,
    required Color accentColor,
    required AppThemeTokens tokens,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: selected
                ? accentColor.withValues(alpha: isDark ? 0.12 : 0.06)
                : tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: selected
                  ? accentColor
                  : tokens.borderColor.withValues(alpha: 0.15),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? accentColor : tokens.textMuted,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      style: TextStyle(color: tokens.textMuted, fontSize: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSnoozeButton(
    String text,
    bool selected,
    VoidCallback onTap,
    AppThemeTokens tokens,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? widget.accentColor.withValues(alpha: 0.12)
                : tokens.cardBackgroundSoft,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected
                  ? widget.accentColor
                  : tokens.borderColor.withValues(alpha: 0.2),
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: selected ? widget.accentColor : tokens.textSecondary,
              fontSize: 11,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewTicket(
    BuildContext context,
    ReminderFormState form,
    AppThemeTokens tokens,
  ) {
    final l10n = AppLocalizations.of(context);
    final timingSummary = formatFormScheduleSummary(context, form);
    final styleName = formatReminderDeliveryLabel(l10n, form.deliveryMode);
    final styleColor = switch (form.deliveryMode) {
      DeliveryMode.silentNotification => tokens.textSecondary,
      DeliveryMode.gentleBeep => tokens.primaryAccent,
      DeliveryMode.strongAlarm => tokens.dangerColor,
    };

    String previewTiming = timingSummary;
    String alertStyleStr = styleName;
    if (form.deliveryMode == DeliveryMode.strongAlarm &&
        form.snoozePolicy != SnoozePolicy.disabled) {
      final mins = form.snoozePolicy == SnoozePolicy.fiveMinutes ? 5 : 10;
      alertStyleStr += ' · ${l10n.reminderSnoozeMinutes(mins)}';
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: widget.accentColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          PremiumRoundIconBadge(
            icon: widget.icon,
            accent: widget.accentColor,
            size: 36,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  previewTiming,
                  style: TextStyle(color: tokens.textSecondary, fontSize: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  alertStyleStr,
                  style: TextStyle(
                    color: styleColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    AppLocalizations l10n,
    AppThemeTokens tokens,
    bool saving,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        border: Border(
          top: BorderSide(color: tokens.borderColor.withValues(alpha: 0.1)),
        ),
      ),
      child: Row(
        children: [
          if (widget.reminder != null && !_isCore) ...[
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.dangerColor,
                  side: BorderSide(
                    color: tokens.dangerColor.withValues(alpha: 0.5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: saving ? null : _disableReminder,
                child: Text(l10n.delete),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            flex: 2,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.accentColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: saving ? null : _saveReminder,
              child: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      widget.reminder == null
                          ? l10n.reminderCreateButton
                          : l10n.reminderSaveChangesButton,
                    ),
            ),
          ),
        ],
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
    showReminderReliabilitySheet(context, ref);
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
    if (result == ReminderSubmitResult.missingLocation) {
      _formController.setSaving(false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).prayerRelativeReminderLocationWarning,
          ),
        ),
      );
      return;
    }
    if (result == ReminderSubmitResult.schedulingFailed) {
      _formController.setSaving(false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).errorLoadingReminders),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).reminderSavedSuccess),
      ),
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
}
