import 'package:flutter/material.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../data/reminder_message_text.dart';
import '../../../core/platform/app_platform.dart';
import '../../../core/theme/app_theme_tokens.dart';
import 'controllers/reminder_form_controller.dart';
import 'controllers/reminder_sheet_submit_controller.dart';
import 'models/reminder_mode.dart';
import 'models/reminder_form_state.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'widgets/reminder_digit_formatter.dart';
import 'widgets/reminder_schedule_helpers.dart';
import 'widgets/reminder_time_preview.dart';
import 'widgets/reminder_weekday_selector.dart';
import 'widgets/reminder_reliability_card.dart';
import '../application/strong_alarm_readiness_controller.dart';
import '../data/reminder_notification_service.dart';
import '../data/reminder_same_minute_policy.dart';
import 'providers/reminders_providers.dart';
import 'alarm_ring_screen.dart';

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
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late final AudioPlayer _audioPlayer;
  String _selectedSchedule = 'daily';

  /// "আরও অপশন" open: from the start when the reminder already has its
  /// own message, so it is never hidden from its writer.
  late bool _showMore = widget.reminder?.note?.trim().isNotEmpty ?? false;

  /// The app's own text for this reminder, shown as the hint of
  /// "Your own message" (editing only).
  String? _appMessage;

  bool get _isCore => widget.reminder?.isCore ?? false;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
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

    _titleController = TextEditingController(
      text: widget.reminder?.title ?? widget.title,
    );
    _noteController = TextEditingController(
      text: widget.reminder?.note ?? widget.note,
    );

    _titleController.addListener(_onTitleChanged);

    final initialDays = _formController.value.selectedDays;
    if (initialDays.isEmpty || initialDays.length == 7) {
      _selectedSchedule = 'daily';
    } else if (initialDays.length == 1) {
      _selectedSchedule = 'weekly';
    } else {
      _selectedSchedule = 'custom';
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(strongAlarmReadinessProvider.notifier).refresh();
      _loadAppMessage();
    });
  }

  Future<void> _loadAppMessage() async {
    final rule = widget.reminder;
    if (rule == null || widget.targetType == ReminderTargetType.custom) return;
    try {
      final resolved = await ref
          .read(reminderNotificationServiceProvider)
          .resolveTitleAndBody(rule.copyWith(note: const Value(null)));
      final text = resolved.$2.trim();
      if (!mounted || text.isEmpty) return;
      setState(() => _appMessage = text);
    } catch (_) {
      // The hint falls back to the generic text.
    }
  }

  void _onTitleChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _titleController.removeListener(_onTitleChanged);
    _titleController.dispose();
    _noteController.dispose();
    _formController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _playDemoTone(ReminderTone tone) async {
    try {
      await _audioPlayer.stop();
      final assetPath = switch (tone) {
        ReminderTone.beep => 'sounds/beep.wav',
        ReminderTone.azan => 'sounds/azan.wav',
        ReminderTone.defaultTone => 'sounds/alarm.wav',
      };
      await _audioPlayer.play(AssetSource(assetPath));
    } catch (e) {
      debugPrint('Error playing demo tone: $e');
    }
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
            final offsetSliderMax = reminderOffsetSliderMax(
              form.mode,
              form.anchorPrayer,
              form.offsetMinutes,
            );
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
            final isCustom = widget.targetType == ReminderTargetType.custom;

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
                        if (isCustom) ...[
                          _buildTitleSection(
                            tokens,
                            TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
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
                                    fontSize: 12,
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
                                    fontSize: 12,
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
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                DropdownButtonFormField<ReminderMode>(
                                  initialValue: form.mode,
                                  dropdownColor: tokens.cardBackground,
                                  menuMaxHeight: 250.0,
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
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '${AppTimeFormatter.localizeDigits(form.offsetMinutes.toString(), l10n.localeName)} ${l10n.minuteShort}',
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
                                  max: offsetSliderMax.toDouble(),
                                  divisions: offsetSliderMax ~/ 5,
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
                                        fontSize: 12,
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
                                              AppTimeFormatter.formatTimeOfDay(
                                                form.selectedTime,
                                                Localizations.localeOf(
                                                  context,
                                                ).languageCode,
                                              ),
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
                                      fontSize: 12,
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
                        if (form.mode == ReminderMode.fixedTime)
                          _buildSameMinuteWarning(form, isWeekly, tokens, l10n),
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
                                  DeliveryMode.silentNotification ||
                              form.deliveryMode ==
                                  DeliveryMode.silentFullScreen,
                          accentColor: tokens.textSecondary,
                          tokens: tokens,
                          onTap: () {
                            final isFullScreen = form.deliveryMode.isFullScreen;
                            _formController.setDeliveryMode(
                              isFullScreen
                                  ? DeliveryMode.silentFullScreen
                                  : DeliveryMode.silentNotification,
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _buildAlertStyleCard(
                          title: l10n.reminderDeliveryGentleTitle,
                          desc: l10n.reminderDeliveryGentleDescription,
                          icon: Icons.notifications_active_rounded,
                          selected:
                              form.deliveryMode == DeliveryMode.gentleBeep ||
                              form.deliveryMode ==
                                  DeliveryMode.gentleFullScreen,
                          accentColor: tokens.primaryAccent,
                          tokens: tokens,
                          onTap: () {
                            final isFullScreen = form.deliveryMode.isFullScreen;
                            _formController.setDeliveryMode(
                              isFullScreen
                                  ? DeliveryMode.gentleFullScreen
                                  : DeliveryMode.gentleBeep,
                            );
                          },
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

                        if (form.deliveryMode != DeliveryMode.strongAlarm) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 2,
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
                            child: SwitchListTile(
                              title: Text(
                                l10n.reminderDeliveryFullScreenOptionTitle,
                                style: TextStyle(
                                  color: tokens.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                form.deliveryMode.isSilent
                                    ? l10n.reminderFullScreenSilentDescription
                                    : l10n.reminderFullScreenGentleDescription,
                                style: TextStyle(
                                  color: tokens.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              contentPadding: EdgeInsets.zero,
                              value: form.deliveryMode.isFullScreen,
                              activeThumbColor: tokens.primaryAccent,
                              onChanged: (val) {
                                if (val) {
                                  if (form.deliveryMode ==
                                          DeliveryMode.silentNotification ||
                                      form.deliveryMode ==
                                          DeliveryMode.silentFullScreen) {
                                    _formController.setDeliveryMode(
                                      DeliveryMode.silentFullScreen,
                                    );
                                  } else {
                                    _formController.setDeliveryMode(
                                      DeliveryMode.gentleFullScreen,
                                    );
                                  }
                                } else {
                                  if (form.deliveryMode ==
                                          DeliveryMode.silentNotification ||
                                      form.deliveryMode ==
                                          DeliveryMode.silentFullScreen) {
                                    _formController.setDeliveryMode(
                                      DeliveryMode.silentNotification,
                                    );
                                  } else {
                                    _formController.setDeliveryMode(
                                      DeliveryMode.gentleBeep,
                                    );
                                  }
                                }
                              },
                            ),
                          ),
                        ],

                        // iOS has no native alarm or full-screen side yet:
                        // say what the reminder does there instead of the
                        // Android permission checks.
                        if (!hasAndroidNativeFeatures &&
                            (form.deliveryMode.isStrong ||
                                form.deliveryMode.isFullScreen)) ...[
                          const SizedBox(height: AppSpacing.sm),
                          _IosDeliveryNote(
                            text: form.deliveryMode.isStrong
                                ? l10n.reminderIosStrongNote
                                : l10n.reminderIosFullScreenNote,
                          ),
                        ],
                        if (hasAndroidNativeFeatures &&
                            (form.deliveryMode.isStrong ||
                                form.deliveryMode.isFullScreen)) ...[
                          const SizedBox(height: AppSpacing.sm),
                          readinessAsync.when(
                            data: (readiness) {
                              final needsReview = form.deliveryMode.isStrong
                                  ? !readiness.requiredReady
                                  : !readiness.notificationsAllowed ||
                                        !readiness.fullScreenIntentAllowed;
                              if (needsReview) {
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
                                            form.deliveryMode.isStrong
                                                ? l10n.reminderStrongReliabilityWarning
                                                : l10n.reminderFullScreenPermissionWarning,
                                            style: TextStyle(
                                              color: tokens.textPrimary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          l10n.reminderReviewReliability,
                                          style: TextStyle(
                                            color: tokens.dangerColor,
                                            fontSize: 12,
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
                        if (hasAndroidNativeFeatures &&
                            form.deliveryMode.isFullScreen) ...[
                          const SizedBox(height: AppSpacing.sm),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _testFullScreenAlert(form),
                              icon: const Icon(
                                Icons.visibility_rounded,
                                size: 18,
                              ),
                              label: Text(l10n.reminderFullScreenPreviewButton),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),

                        // PREVIEW
                        _buildStepHeader(
                          context,
                          4,
                          l10n.reminderPreviewTitle,
                          tokens,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _buildPreviewTicket(context, form, tokens),
                        if (form.deliveryMode == DeliveryMode.strongAlarm) ...[
                          const SizedBox(height: AppSpacing.md),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _testAlarmUI(context, form),
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                size: 20,
                              ),
                              label: Text(l10n.reminderTestAlarmScreenUi),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: tokens.primaryAccent
                                    .withValues(alpha: 0.1),
                                foregroundColor: tokens.primaryAccent,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        // Less used settings, folded (UX audit P3,
                        // 2026-12-14): the sheet's first screen is type,
                        // time, alert style and preview.
                        if (form.deliveryMode == DeliveryMode.strongAlarm ||
                            !isCustom) ...[
                          _buildMoreOptionsToggle(
                            l10n,
                            tokens,
                            strong:
                                form.deliveryMode == DeliveryMode.strongAlarm,
                            message: !isCustom,
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            alignment: Alignment.topCenter,
                            child: !_showMore
                                ? const SizedBox(width: double.infinity)
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      const SizedBox(height: AppSpacing.md),
                                      // STEP 4: SNOOZE (Render only for Strong Alarm)
                                      if (form.deliveryMode ==
                                          DeliveryMode.strongAlarm) ...[
                                        _buildStepHeader(
                                          context,
                                          null,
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
                                              color: tokens.borderColor
                                                  .withValues(alpha: 0.15),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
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
                                                    "${AppTimeFormatter.localizeDigits('5', l10n.localeName)} ${l10n.minuteShort}",
                                                    form.snoozePolicy ==
                                                        SnoozePolicy
                                                            .fiveMinutes,
                                                    () {
                                                      _formController
                                                          .setSnoozePolicy(
                                                            SnoozePolicy
                                                                .fiveMinutes,
                                                          );
                                                    },
                                                    tokens,
                                                  ),
                                                  const SizedBox(
                                                    width: AppSpacing.xs,
                                                  ),
                                                  _buildSnoozeButton(
                                                    "${AppTimeFormatter.localizeDigits('10', l10n.localeName)} ${l10n.minuteShort}",
                                                    form.snoozePolicy ==
                                                        SnoozePolicy.tenMinutes,
                                                    () {
                                                      _formController
                                                          .setSnoozePolicy(
                                                            SnoozePolicy
                                                                .tenMinutes,
                                                          );
                                                    },
                                                    tokens,
                                                  ),
                                                  const SizedBox(
                                                    width: AppSpacing.xs,
                                                  ),
                                                  _buildSnoozeButton(
                                                    l10n.none,
                                                    form.snoozePolicy ==
                                                        SnoozePolicy.disabled,
                                                    () {
                                                      _formController
                                                          .setSnoozePolicy(
                                                            SnoozePolicy
                                                                .disabled,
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

                                        // RINGTONE (Render only for Strong Alarm)
                                        _buildStepHeader(
                                          context,
                                          null,
                                          l10n.reminderRingtoneTitle,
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
                                              color: tokens.borderColor
                                                  .withValues(alpha: 0.15),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                l10n.reminderRingtoneTitle,
                                                style: TextStyle(
                                                  color: tokens.textPrimary,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Row(
                                                children: [
                                                  _buildSnoozeButton(
                                                    l10n.ringtoneDefault,
                                                    form.tone ==
                                                        ReminderTone
                                                            .defaultTone,
                                                    () {
                                                      _formController.setTone(
                                                        ReminderTone
                                                            .defaultTone,
                                                      );
                                                      _playDemoTone(
                                                        ReminderTone
                                                            .defaultTone,
                                                      );
                                                    },
                                                    tokens,
                                                  ),
                                                  const SizedBox(
                                                    width: AppSpacing.xs,
                                                  ),
                                                  _buildSnoozeButton(
                                                    l10n.ringtoneBeep,
                                                    form.tone ==
                                                        ReminderTone.beep,
                                                    () {
                                                      _formController.setTone(
                                                        ReminderTone.beep,
                                                      );
                                                      _playDemoTone(
                                                        ReminderTone.beep,
                                                      );
                                                    },
                                                    tokens,
                                                  ),
                                                  const SizedBox(
                                                    width: AppSpacing.xs,
                                                  ),
                                                  _buildSnoozeButton(
                                                    l10n.ringtoneAzan,
                                                    form.tone ==
                                                        ReminderTone.azan,
                                                    () {
                                                      _formController.setTone(
                                                        ReminderTone.azan,
                                                      );
                                                      _playDemoTone(
                                                        ReminderTone.azan,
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

                                        _buildStepHeader(
                                          context,
                                          null,
                                          l10n.reminderMissionOptional,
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
                                              color: tokens.borderColor
                                                  .withValues(alpha: 0.15),
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Column(
                                                children: [
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: _buildSnoozeButton(
                                                          l10n.none,
                                                          form.missionType !=
                                                                  'dhikr' &&
                                                              form.missionType !=
                                                                  'typing' &&
                                                              form.missionType !=
                                                                  'husna',
                                                          () {
                                                            _formController
                                                                .setMissionType(
                                                                  null,
                                                                );
                                                            _formController
                                                                .setMissionTarget(
                                                                  null,
                                                                );
                                                            _formController
                                                                .setMissionDhikrText(
                                                                  null,
                                                                );
                                                          },
                                                          tokens,
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                        width: AppSpacing.xs,
                                                      ),
                                                      Expanded(
                                                        child: _buildSnoozeButton(
                                                          l10n.reminderMissionDhikr,
                                                          form.missionType ==
                                                              'dhikr',
                                                          () {
                                                            _formController
                                                                .setMissionType(
                                                                  'dhikr',
                                                                );
                                                            _formController
                                                                .setMissionTarget(
                                                                  form.missionTarget ??
                                                                      10,
                                                                );
                                                            _formController
                                                                .setMissionDhikrText(
                                                                  form.missionDhikrText ??
                                                                      l10n.reminderMissionDhikrDefault,
                                                                );
                                                          },
                                                          tokens,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(
                                                    height: AppSpacing.xs,
                                                  ),
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: _buildSnoozeButton(
                                                          l10n.reminderMissionTyping,
                                                          form.missionType ==
                                                              'typing',
                                                          () {
                                                            _formController
                                                                .setMissionType(
                                                                  'typing',
                                                                );
                                                            _formController
                                                                .setMissionDhikrText(
                                                                  form.missionDhikrText ??
                                                                      'Subhanallahi wa bihamdihi',
                                                                );
                                                          },
                                                          tokens,
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                        width: AppSpacing.xs,
                                                      ),
                                                      Expanded(
                                                        child: _buildSnoozeButton(
                                                          l10n.reminderMissionHusna,
                                                          form.missionType ==
                                                              'husna',
                                                          () {
                                                            _formController
                                                                .setMissionType(
                                                                  'husna',
                                                                );
                                                            _formController
                                                                .setMissionTarget(
                                                                  form.missionTarget ??
                                                                      10,
                                                                );
                                                          },
                                                          tokens,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                              if (form.missionType ==
                                                  'dhikr') ...[
                                                const SizedBox(
                                                  height: AppSpacing.md,
                                                ),
                                                TextFormField(
                                                  initialValue:
                                                      missionDhikrDisplayText(
                                                        l10n,
                                                        form.missionDhikrText,
                                                      ),
                                                  decoration: InputDecoration(
                                                    labelText: l10n
                                                        .reminderMissionDhikrTextLabel,
                                                    border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    contentPadding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 12,
                                                          vertical: 8,
                                                        ),
                                                  ),
                                                  onChanged: (val) {
                                                    _formController
                                                        .setMissionDhikrText(
                                                          val,
                                                        );
                                                  },
                                                ),
                                              ],
                                              if (form.missionType == 'dhikr' ||
                                                  form.missionType ==
                                                      'husna') ...[
                                                const SizedBox(
                                                  height: AppSpacing.md,
                                                ),
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Text(
                                                      l10n.reminderMissionTapCountLabel,
                                                      style: TextStyle(
                                                        color: tokens
                                                            .textSecondary,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    DropdownButton<int>(
                                                      value:
                                                          form.missionTarget ??
                                                          10,
                                                      dropdownColor:
                                                          tokens.cardBackground,
                                                      items: [
                                                        DropdownMenuItem(
                                                          value: 10,
                                                          child: Text(
                                                            localizeReminderDigits(
                                                              '10 Times',
                                                              l10n.localeName,
                                                            ),
                                                          ),
                                                        ),
                                                        DropdownMenuItem(
                                                          value: 20,
                                                          child: Text(
                                                            localizeReminderDigits(
                                                              '20 Times',
                                                              l10n.localeName,
                                                            ),
                                                          ),
                                                        ),
                                                        DropdownMenuItem(
                                                          value: 33,
                                                          child: Text(
                                                            localizeReminderDigits(
                                                              '33 Times',
                                                              l10n.localeName,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                      onChanged: (val) {
                                                        if (val != null) {
                                                          _formController
                                                              .setMissionTarget(
                                                                val,
                                                              );
                                                        }
                                                      },
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.lg),
                                      ],

                                      if (!isCustom) ...[
                                        _buildOwnMessageSection(tokens),
                                        const SizedBox(height: AppSpacing.lg),
                                      ],
                                    ],
                                  ),
                          ),
                        ],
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
    final isCustom = widget.targetType == ReminderTargetType.custom;
    final headerTitle = isCustom
        ? (widget.reminder == null
              ? l10n.newCustomReminderTitle
              : l10n.editCustomReminderTitle)
        : (widget.reminder == null
              ? l10n.reminderCreateTitle
              : l10n.reminderEditTitle);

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
              headerTitle,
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

  /// The "আরও অপশন" row that opens the folded settings.
  Widget _buildMoreOptionsToggle(
    AppLocalizations l10n,
    AppThemeTokens tokens, {
    required bool strong,
    required bool message,
  }) {
    final hint = strong && message
        ? l10n.reminderMoreOptionsAlarmHint
        : strong
        ? l10n.reminderMoreOptionsAlarmOnlyHint
        : l10n.reminderMoreOptionsMessageHint;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _showMore = !_showMore),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Icon(Icons.tune_rounded, color: widget.accentColor, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.reminderMoreOptions,
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    hint,
                    style: TextStyle(color: tokens.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(
              _showMore
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              color: tokens.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  /// [stepNum] null: a sub-step inside "আরও অপশন" (a dot, no number).
  Widget _buildStepHeader(
    BuildContext context,
    int? stepNum,
    String title,
    AppThemeTokens tokens,
  ) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: widget.accentColor.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              stepNum == null
                  ? '•'
                  : localizeReminderCount(
                      stepNum,
                      AppLocalizations.of(context).localeName,
                    ),
              style: TextStyle(
                color: widget.accentColor,
                fontSize: 12,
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
                    fontSize: 12,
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

  /// Other fixed-time reminders at the chosen minute. Only a hint: saving is
  /// never blocked, and the louder one makes the sound
  /// (reminder_same_minute_policy).
  Widget _buildSameMinuteWarning(
    ReminderFormState form,
    bool isWeekly,
    AppThemeTokens tokens,
    AppLocalizations l10n,
  ) {
    final rules = ref.watch(allRemindersProvider).asData?.value;
    if (rules == null) return const SizedBox.shrink();
    final clashes = sameMinuteFixedReminders(
      rules: rules,
      hour: form.selectedTime.hour,
      minute: form.selectedTime.minute,
      days: isWeekly ? form.selectedDays.toList() : const <int>[],
      excludeRuleId: widget.reminder?.id,
    );
    if (clashes.isEmpty) return const SizedBox.shrink();
    final names = clashes
        .map(
          (rule) =>
              getLocalizedReminderTitle(context, rule.titleKey, rule.title),
        )
        .join(', ');
    return Padding(
      key: const ValueKey('reminder-same-minute-warning'),
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: tokens.warningColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(color: tokens.warningColor.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.schedule_rounded, color: tokens.warningColor, size: 18),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                l10n.reminderSameMinuteWarning(names),
                style: TextStyle(color: tokens.textPrimary, fontSize: 12),
              ),
            ),
            TextButton(
              onPressed: () {
                final moved =
                    form.selectedTime.hour * 60 + form.selectedTime.minute + 5;
                _formController.setTime(
                  TimeOfDay(hour: (moved ~/ 60) % 24, minute: moved % 60),
                );
              },
              child: Text(l10n.reminderSameMinuteMoveFive),
            ),
          ],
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
                      style: TextStyle(color: tokens.textMuted, fontSize: 12),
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
              fontSize: 12,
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
      DeliveryMode.silentFullScreen => tokens.warningColor,
      DeliveryMode.gentleFullScreen => tokens.warningColor,
      DeliveryMode.strongAlarm => tokens.dangerColor,
    };

    String previewTiming = timingSummary;
    String alertStyleStr = styleName;
    if (form.deliveryMode == DeliveryMode.strongAlarm &&
        form.snoozePolicy != SnoozePolicy.disabled) {
      final mins = form.snoozePolicy == SnoozePolicy.fiveMinutes ? 5 : 10;
      alertStyleStr +=
          ' · ${AppTimeFormatter.localizeDigits(l10n.reminderSnoozeMinutes(mins), l10n.localeName)}';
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
                  getLocalizedReminderTitle(
                    context,
                    widget.reminder?.titleKey,
                    widget.title,
                  ),
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  previewTiming,
                  style: TextStyle(color: tokens.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  alertStyleStr,
                  style: TextStyle(
                    color: styleColor,
                    fontSize: 12,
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
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed:
                  (saving ||
                      (widget.targetType == ReminderTargetType.custom &&
                          _titleController.text.trim().isEmpty))
                  ? null
                  : _saveReminder,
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
    // The readiness checks are Android settings; on iOS saving asks for the
    // notification permission like any other reminder.
    if (hasAndroidNativeFeatures &&
        _formController.value.deliveryMode == DeliveryMode.strongAlarm) {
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
    final titleToSave = widget.targetType == ReminderTargetType.custom
        ? _titleController.text.trim()
        : widget.title;
    // Other reminders keep the user's own message; empty goes back to the
    // app's text.
    final typedNote = _noteController.text.trim();
    final noteToSave = widget.targetType == ReminderTargetType.custom
        ? typedNote
        : (typedNote.isEmpty ? null : typedNote);

    final result = await ReminderSheetSubmitController(ref).save(
      form: _formController.value,
      targetType: widget.targetType,
      targetId: widget.targetId,
      title: titleToSave,
      note: noteToSave,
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

  /// Shows the full-screen reminder right away, exactly as it will appear
  /// (title and text resolved the same way the real reminder resolves them).
  Future<void> _testFullScreenAlert(ReminderFormState form) async {
    if (!form.deliveryMode.isFullScreen) return;
    final l10n = AppLocalizations.of(context);
    final service = ref.read(reminderNotificationServiceProvider);
    final typedTitle = _titleController.text.trim().isEmpty
        ? widget.title
        : _titleController.text.trim();
    final typedNote = _noteController.text.trim();
    var title = typedTitle;
    var body = typedNote;
    final existing = widget.reminder;
    if (existing != null) {
      final resolved = await service.resolveTitleAndBody(
        existing.copyWith(
          title: typedTitle,
          note: Value(typedNote.isEmpty ? null : typedNote),
        ),
      );
      title = resolved.$1;
      body = resolved.$2;
    }
    final shown = await service.previewFullScreenReminder(
      title: title,
      body: body,
      mode: form.deliveryMode,
    );
    if (!mounted || shown) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.reminderFullScreenPreviewFailed)),
    );
  }

  void _testAlarmUI(BuildContext context, ReminderFormState form) {
    final demoRule = ReminderRule(
      id: 'demo',
      remoteId: 'demo',
      targetType: widget.targetType.value,
      targetId: widget.targetId,
      // The reminder's own title keys, so the test screen shows the title
      // in the app's language ("ফজরের নামাজ", not "Fajr Prayer").
      title: widget.reminder?.title ?? widget.title,
      titleKey: widget.reminder?.titleKey,
      descriptionKey: widget.reminder?.descriptionKey,
      note: widget.reminder?.note,
      scheduleType: ReminderScheduleType.fixedTime.value,
      isEnabled: true,
      syncStatus: SyncStatus.pending.value,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      version: 1,
      isCore: false,
      canDisable: true,
      anchorPrayer: form.anchorPrayer,
      offsetMinutes: form.offsetMinutes,
      daysOfWeek: form.selectedDays.isEmpty
          ? null
          : form.selectedDays.toList().join(','),
      deliveryMode: form.deliveryMode.value,
      snoozePolicy: form.snoozePolicy.value,
      tone: form.tone.value,
      vibrationEnabled: form.vibrationEnabled,
      missionType: form.missionType,
      missionTarget: form.missionTarget,
      missionDhikrText: form.missionDhikrText,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AlarmRingScreen(
          ruleId: 'demo',
          occurrenceId: 'demo',
          accentColor: widget.accentColor,
          demoRule: demoRule,
        ),
      ),
    );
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

  // ignore: unused_element
  Widget _buildCustomFlow(
    BuildContext context,
    ReminderFormState form,
    AppThemeTokens tokens,
    AppLocalizations l10n,
    AsyncValue<StrongAlarmReadiness> readinessAsync,
    bool isDark,
  ) {
    final labelStyle = TextStyle(
      color: tokens.textSecondary,
      fontSize: 12,
      fontWeight: FontWeight.bold,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildHeader(l10n, tokens),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Reminder Title
                _buildTitleSection(tokens, labelStyle),
                const SizedBox(height: AppSpacing.md),

                // 2. Schedule Selector
                _buildScheduleSelector(tokens, widget.accentColor, isDark),
                if (_selectedSchedule == 'weekly') ...[
                  const SizedBox(height: AppSpacing.sm),
                  _buildWeeklyDaySelector(form, tokens, widget.accentColor),
                ] else if (_selectedSchedule == 'custom') ...[
                  const SizedBox(height: AppSpacing.sm),
                  _buildCustomRepeatSelector(form, tokens, widget.accentColor),
                ],
                const SizedBox(height: AppSpacing.md),

                // 3. Time Selector
                _buildTimeSection(form, tokens, widget.accentColor),
                const SizedBox(height: AppSpacing.md),

                // 4. Alert Style Selector
                Text(l10n.deliveryMode, style: labelStyle),
                const SizedBox(height: AppSpacing.xs),
                _buildAlertStyleCard(
                  title: l10n.reminderDeliverySilentTitle,
                  desc: l10n.reminderDeliverySilentDescription,
                  icon: Icons.notifications_off_rounded,
                  selected:
                      form.deliveryMode == DeliveryMode.silentNotification,
                  accentColor: tokens.textMuted,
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
                  selected: form.deliveryMode == DeliveryMode.gentleBeep,
                  accentColor: tokens.primaryAccent,
                  tokens: tokens,
                  onTap: () =>
                      _formController.setDeliveryMode(DeliveryMode.gentleBeep),
                ),
                const SizedBox(height: AppSpacing.xs),
                _buildAlertStyleCard(
                  title: l10n.reminderDeliveryStrongTitle,
                  desc: l10n.reminderDeliveryStrongDescription,
                  icon: Icons.alarm_rounded,
                  selected: form.deliveryMode == DeliveryMode.strongAlarm,
                  accentColor: tokens.dangerColor,
                  tokens: tokens,
                  onTap: () =>
                      _formController.setDeliveryMode(DeliveryMode.strongAlarm),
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
                              color: tokens.dangerColor.withValues(alpha: 0.08),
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
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  l10n.reminderReviewReliability,
                                  style: TextStyle(
                                    color: tokens.dangerColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    decoration: TextDecoration.underline,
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
                  const SizedBox(height: AppSpacing.md),

                  // Snooze Duration Selector
                  Text(l10n.reminderSnoozeDurationTitle, style: labelStyle),
                  const SizedBox(height: AppSpacing.xs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.cardBackground,
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(
                        color: tokens.borderColor.withValues(alpha: 0.15),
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
                              "${AppTimeFormatter.localizeDigits('5', l10n.localeName)} ${l10n.minuteShort}",
                              form.snoozePolicy == SnoozePolicy.fiveMinutes,
                              () {
                                _formController.setSnoozePolicy(
                                  SnoozePolicy.fiveMinutes,
                                );
                              },
                              tokens,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            _buildSnoozeButton(
                              "${AppTimeFormatter.localizeDigits('10', l10n.localeName)} ${l10n.minuteShort}",
                              form.snoozePolicy == SnoozePolicy.tenMinutes,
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
                              form.snoozePolicy == SnoozePolicy.disabled,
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
                ],
                const SizedBox(height: AppSpacing.md),

                // 5. Preview
                Text(l10n.reminderPreviewTitle, style: labelStyle),
                const SizedBox(height: AppSpacing.xs),
                _buildCustomPreviewTicket(context, form, tokens),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        ),
        _buildActionButtons(l10n, tokens, form.saving),
      ],
    );
  }

  /// "Your own message" for prayer, azkar, amal and other built-in
  /// reminders: shown in the notification and on the full screen instead of
  /// the app's text.
  Widget _buildOwnMessageSection(AppThemeTokens tokens) {
    final l10n = AppLocalizations.of(context);
    final hasText = _noteController.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.reminderOwnMessageTitle,
          style: TextStyle(
            color: tokens.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          l10n.reminderOwnMessageHelp,
          style: TextStyle(color: tokens.textMuted, fontSize: 12),
        ),
        const SizedBox(height: AppSpacing.xs),
        PremiumTextField(
          key: const ValueKey('reminder-own-message-field'),
          controller: _noteController,
          hintText: _appMessage ?? l10n.reminderOwnMessageHint,
          minLines: 2,
          maxLines: 4,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
        ),
        if (hasText)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              key: const ValueKey('reminder-own-message-reset'),
              icon: const Icon(Icons.restart_alt_rounded, size: 16),
              label: Text(l10n.reminderOwnMessageReset),
              onPressed: () => setState(_noteController.clear),
            ),
          ),
      ],
    );
  }

  Widget _buildTitleSection(AppThemeTokens tokens, TextStyle labelStyle) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.reminderTitle, style: labelStyle),
        const SizedBox(height: AppSpacing.xs),
        PremiumTextField(
          controller: _titleController,
          hintText: l10n.reminderTitleHint,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            setState(() {});
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Text(l10n.reminderNoteOptional, style: labelStyle),
        const SizedBox(height: AppSpacing.xs),
        PremiumTextField(
          controller: _noteController,
          hintText: l10n.reminderNoteHint,
          maxLines: 2,
          textInputAction: TextInputAction.done,
          onChanged: (_) {
            setState(() {});
          },
        ),
      ],
    );
  }

  Widget _buildScheduleSelector(
    AppThemeTokens tokens,
    Color accentColor,
    bool isDark,
  ) {
    final options = [
      ('daily', 'Daily'),
      ('weekly', 'Weekly'),
      ('custom', 'Custom Repeat'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context).reminderScheduleLabel,
          style: TextStyle(
            color: tokens.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: options.map((opt) {
            final isSelected = _selectedSchedule == opt.$1;
            final Color bg = isSelected ? accentColor : tokens.cardBackground;
            final Color fg = isSelected
                ? Theme.of(context).colorScheme.onPrimary
                : tokens.textSecondary;
            final Color border = isSelected
                ? accentColor
                : tokens.borderColor.withValues(alpha: 0.15);

            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3.0),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _changeSchedule(opt.$1),
                    borderRadius: BorderRadius.circular(tokens.pillRadius),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(tokens.pillRadius),
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        opt.$2,
                        style: TextStyle(
                          color: fg,
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  void _changeSchedule(String schedule) {
    setState(() {
      _selectedSchedule = schedule;
      if (schedule == 'daily') {
        _formController.setDays(const {});
      } else if (schedule == 'weekly') {
        _formController.setDays({DateTime.now().weekday});
      } else if (schedule == 'custom') {
        _formController.setDays({DateTime.now().weekday});
      }
    });
  }

  Widget _buildWeeklyDaySelector(
    ReminderFormState form,
    AppThemeTokens tokens,
    Color accentColor,
  ) {
    final l10n = AppLocalizations.of(context);
    final currentDay = form.selectedDays.firstOrNull ?? DateTime.now().weekday;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.repeatDays,
          style: TextStyle(
            color: tokens.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (var day = DateTime.monday; day <= DateTime.sunday; day++)
              PremiumCategoryChip(
                label: reminderWeekdayLabel(context, day),
                selected: currentDay == day,
                accent: accentColor,
                onSelected: (selected) {
                  if (selected) {
                    _formController.setDays({day});
                  }
                },
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildCustomRepeatSelector(
    ReminderFormState form,
    AppThemeTokens tokens,
    Color accentColor,
  ) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.repeatDays,
          style: TextStyle(
            color: tokens.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (var day = DateTime.monday; day <= DateTime.sunday; day++)
              PremiumCategoryChip(
                label: reminderWeekdayLabel(context, day),
                selected: form.selectedDays.contains(day),
                accent: accentColor,
                onSelected: (selected) {
                  final next = Set<int>.of(form.selectedDays);
                  if (selected) {
                    next.add(day);
                  } else {
                    next.remove(day);
                  }
                  _formController.setDays(next);
                },
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildTimeSection(
    ReminderFormState form,
    AppThemeTokens tokens,
    Color accentColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context).reminderTimeLabel,
          style: TextStyle(
            color: tokens.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.cardBackground,
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    border: Border.all(
                      color: tokens.borderColor.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.access_time_filled_rounded,
                        color: accentColor,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        AppTimeFormatter.formatTimeOfDay(
                          form.selectedTime,
                          Localizations.localeOf(context).languageCode,
                        ),
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.arrow_drop_down_rounded,
                        color: tokens.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        FixedReminderTimePreview(
          selectedTime: form.selectedTime,
          selectedDays: form.selectedDays,
          accentColor: accentColor,
        ),
      ],
    );
  }

  Widget _buildCustomPreviewTicket(
    BuildContext context,
    ReminderFormState form,
    AppThemeTokens tokens,
  ) {
    final l10n = AppLocalizations.of(context);
    final timeStr = AppTimeFormatter.formatTimeOfDay(
      form.selectedTime,
      Localizations.localeOf(context).languageCode,
    );

    String repeatStr = '';
    if (_selectedSchedule == 'daily') {
      repeatStr = l10n.everyDay;
    } else if (_selectedSchedule == 'weekly') {
      repeatStr = l10n.reminderWeeklyOnDay(
        reminderWeekdayLabel(
          context,
          form.selectedDays.firstOrNull ?? DateTime.now().weekday,
        ),
      );
    } else {
      final sortedDays = form.selectedDays.toList()..sort();
      repeatStr = sortedDays.isEmpty
          ? l10n.everyDay
          : sortedDays.map((d) => reminderWeekdayLabel(context, d)).join(', ');
    }

    final styleName = formatReminderDeliveryLabel(l10n, form.deliveryMode);
    final styleColor = switch (form.deliveryMode) {
      DeliveryMode.silentNotification => tokens.textSecondary,
      DeliveryMode.gentleBeep => tokens.primaryAccent,
      DeliveryMode.silentFullScreen => tokens.warningColor,
      DeliveryMode.gentleFullScreen => tokens.warningColor,
      DeliveryMode.strongAlarm => tokens.dangerColor,
    };

    String alertStyleStr = '$styleName · ${l10n.reminderQuickActionCustom}';
    if (form.deliveryMode == DeliveryMode.strongAlarm &&
        form.snoozePolicy != SnoozePolicy.disabled) {
      final mins = form.snoozePolicy == SnoozePolicy.fiveMinutes ? 5 : 10;
      alertStyleStr =
          '$styleName (${AppTimeFormatter.localizeDigits(l10n.reminderSnoozeMinutes(mins), l10n.localeName)}) · ${l10n.reminderQuickActionCustom}';
    }

    final titleText = _titleController.text.trim().isEmpty
        ? l10n.reminderTitleHint
        : _titleController.text.trim();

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
            size: 40,
            iconSize: 20,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleText,
                  style: TextStyle(
                    color: _titleController.text.trim().isEmpty
                        ? tokens.textMuted
                        : tokens.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$timeStr · $repeatStr',
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  alertStyleStr,
                  style: TextStyle(
                    color: styleColor,
                    fontSize: 12,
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
}

/// What a Strong or full-screen reminder does on iOS (see the l10n texts).
class _IosDeliveryNote extends StatelessWidget {
  const _IosDeliveryNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tokens.warningColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tokens.warningColor.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: tokens.warningColor,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: tokens.textPrimary, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
