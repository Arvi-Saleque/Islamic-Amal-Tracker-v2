import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/time_picker/app_time_picker.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../reminders/presentation/controllers/reminder_sheet_submit_controller.dart';
import '../../reminders/presentation/providers/reminders_providers.dart';
import '../data/jamaah_settings_repository.dart';
import '../data/prayer_notification_scheduler.dart';
import '../data/prayer_settings_repository.dart';
import 'widgets/prayer_helpers.dart';

class JamaahSettingsPanel extends ConsumerStatefulWidget {
  const JamaahSettingsPanel({super.key});

  @override
  ConsumerState<JamaahSettingsPanel> createState() =>
      _JamaahSettingsPanelState();
}

class _JamaahSettingsPanelState extends ConsumerState<JamaahSettingsPanel> {
  String? _expandedPrayerKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final jamaahSettingsAsync = ref.watch(jamaahSettingsProvider);

    return jamaahSettingsAsync.when(
      data: (settings) => _buildContent(context, settings),
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (err, _) => Center(child: Text(l10n.commonSomethingWentWrong)),
    );
  }

  Widget _buildContent(BuildContext context, JamaahSettings settings) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    final prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha', 'jumuah'];
    final allRules = ref.watch(allRemindersProvider).asData?.value ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.group_rounded, color: tokens.primaryAccent, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Text(
              l10n.jamaahReminderHubTitle,
              style: TextStyle(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          l10n.jamaahReminderHubSubtitle,
          style: TextStyle(color: tokens.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: AppSpacing.md),
        ...prayers.map((prayer) {
          final isExpanded = _expandedPrayerKey == prayer;
          final regularTime = settings.getRegular(prayer);
          final today = DateTime.now();
          final overrideTime = settings.getOverride(today, prayer);
          final hasOverride = overrideTime != null;

          final displayName = prayer == 'jumuah'
              ? l10n.jumuah
              : prayerNameLabel(l10n, prayer);

          // Find existing before_jamaah reminder rule for this prayer
          final matchingRules = allRules.where(
            (r) =>
                r.scheduleType == ReminderScheduleType.beforeJamaah.value &&
                (r.anchorPrayer == prayer || r.prayerName == prayer) &&
                r.isEnabled &&
                r.deletedAt == null,
          );
          final ReminderRule? rule = matchingRules.isEmpty
              ? null
              : matchingRules.first;

          final offset = rule != null
              ? (rule.anchorOffset ?? rule.offsetMinutes ?? 0)
              : 0;
          final modeVal = rule != null
              ? rule.deliveryMode
              : DeliveryMode.gentleBeep.value;
          final deliveryMode = DeliveryMode.values.firstWhere(
            (m) => m.value == modeVal,
            orElse: () => DeliveryMode.gentleBeep,
          );

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Material(
              color: Colors.transparent,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                decoration: BoxDecoration(
                  color: tokens.cardBackground,
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  border: Border.all(
                    color: isExpanded
                        ? tokens.primaryAccent.withValues(alpha: 0.5)
                        : tokens.borderColor.withValues(alpha: 0.5),
                    width: isExpanded ? 1.5 : 1,
                  ),
                  boxShadow: isExpanded
                      ? [
                          BoxShadow(
                            color: tokens.primaryAccent.withValues(alpha: 0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    InkWell(
                      onTap: () {
                        setState(() {
                          _expandedPrayerKey = isExpanded ? null : prayer;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.md,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color:
                                    (isExpanded
                                            ? tokens.primaryAccent
                                            : tokens.settingsAccent)
                                        .withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.group_rounded,
                                size: 18,
                                color: isExpanded
                                    ? tokens.primaryAccent
                                    : tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    displayName,
                                    style: TextStyle(
                                      color: tokens.textPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (regularTime != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      AppTimeFormatter.localizeDigits(
                                        hasOverride
                                            ? '${l10n.todayJamaahLabel} ${overrideTime.format(context)}'
                                            : '${l10n.jamaahLabel} ${regularTime.format(context)}',
                                        l10n.localeName,
                                      ),
                                      style: TextStyle(
                                        color: hasOverride
                                            ? tokens.warningColor
                                            : tokens.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (rule != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.primaryAccent.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: tokens.primaryAccent.withValues(
                                      alpha: 0.2,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  AppTimeFormatter.localizeDigits(
                                    l10n.minutesBefore(offset),
                                    l10n.localeName,
                                  ),
                                  style: TextStyle(
                                    color: tokens.primaryAccent,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Icon(
                              isExpanded
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              color: tokens.textMuted,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedCrossFade(
                      firstChild: const SizedBox.shrink(),
                      secondChild: Padding(
                        padding: const EdgeInsets.only(
                          left: AppSpacing.md,
                          right: AppSpacing.md,
                          bottom: AppSpacing.md,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Divider(height: 1),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  l10n.regularJamaahTime,
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    backgroundColor: tokens.primaryAccent
                                        .withValues(alpha: 0.08),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  icon: Icon(
                                    Icons.access_time_rounded,
                                    size: 14,
                                    color: tokens.primaryAccent,
                                  ),
                                  label: Text(
                                    regularTime != null
                                        ? AppTimeFormatter.localizeDigits(
                                            regularTime.format(context),
                                            l10n.localeName,
                                          )
                                        : l10n.notSet,
                                    style: TextStyle(
                                      color: tokens.primaryAccent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  onPressed: () => _pickRegularTime(
                                    context,
                                    prayer,
                                    regularTime,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: Checkbox(
                                        value: hasOverride,
                                        activeColor: tokens.warningColor,
                                        onChanged: (val) {
                                          if (val == true) {
                                            _pickOverrideTime(
                                              context,
                                              prayer,
                                              overrideTime ??
                                                  regularTime ??
                                                  const TimeOfDay(
                                                    hour: 12,
                                                    minute: 0,
                                                  ),
                                            );
                                          } else {
                                            _clearOverrideTime(context, prayer);
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      l10n.todayOverride,
                                      style: TextStyle(
                                        color: tokens.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                if (hasOverride)
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      backgroundColor: tokens.warningColor
                                          .withValues(alpha: 0.08),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: Text(
                                      AppTimeFormatter.localizeDigits(
                                        overrideTime.format(context),
                                        l10n.localeName,
                                      ),
                                      style: TextStyle(
                                        color: tokens.warningColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    onPressed: () => _pickOverrideTime(
                                      context,
                                      prayer,
                                      overrideTime,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              l10n.beforeJamaahOffset,
                              style: TextStyle(
                                color: tokens.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _OffsetSelector(
                              selectedOffset: offset,
                              onSelected: (newOffset) => _updateJamaahReminder(
                                prayer,
                                displayName,
                                newOffset,
                                deliveryMode,
                                rule,
                              ),
                            ),
                            if (offset > 0) ...[
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                l10n.deliveryMode,
                                style: TextStyle(
                                  color: tokens.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _AlertStyleSelector(
                                selectedMode: deliveryMode,
                                onSelected: (newMode) => _updateJamaahReminder(
                                  prayer,
                                  displayName,
                                  offset,
                                  newMode,
                                  rule,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      crossFadeState: isExpanded
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 200),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _updateJamaahReminder(
    String prayer,
    String displayName,
    int offsetMinutes,
    DeliveryMode mode,
    ReminderRule? existingRule,
  ) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(reminderRepositoryProvider);
    final scheduler = ref.read(prayerNotificationSchedulerProvider);
    final targetId = '${prayer}_jamaah';

    if (offsetMinutes == 0) {
      if (existingRule != null) {
        await ReminderSheetSubmitController(ref).disable(
          reminder: existingRule,
          targetType: ReminderTargetType.prayer,
          targetId: targetId,
        );
      }
      return;
    }

    final savedRule = await repo.savePrayerRelativeReminder(
      targetType: ReminderTargetType.prayer,
      targetId: targetId,
      title: l10n.jamaahReminderTitle(displayName),
      scheduleType: ReminderScheduleType.beforeJamaah,
      anchorPrayer: prayer,
      anchorOffset: offsetMinutes,
      deliveryMode: mode,
    );

    final reminderOutcome = await runPrayerRescheduleAction(() async {
      final settings = await ref.read(prayerTimeSettingsProvider.future);
      if (settings.hasLocation) {
        await scheduler.scheduleRuleForDays(savedRule, settings);
      }
    });
    _showReminderUpdateWarning(reminderOutcome);
  }

  Future<void> _pickRegularTime(
    BuildContext context,
    String prayer,
    TimeOfDay? initial,
  ) async {
    final l10n = AppLocalizations.of(context);
    final picked = await AppTimePicker.show(
      context: context,
      initialTime: initial ?? const TimeOfDay(hour: 12, minute: 0),
      title: l10n.timePicker_selectTime,
    );

    if (picked == null) return;

    final repo = ref.read(jamaahSettingsRepositoryProvider);
    await repo.saveRegularTime(prayer, picked);
    _showReminderUpdateWarning(await _reschedulePrayer(prayer));
  }

  Future<void> _pickOverrideTime(
    BuildContext context,
    String prayer,
    TimeOfDay initial,
  ) async {
    final l10n = AppLocalizations.of(context);
    final picked = await AppTimePicker.show(
      context: context,
      initialTime: initial,
      title: l10n.timePicker_selectTime,
    );

    if (picked == null) return;

    final repo = ref.read(jamaahSettingsRepositoryProvider);
    final today = DateTime.now();
    await repo.saveOverrideTime(today, prayer, picked);
    _showReminderUpdateWarning(await _reschedulePrayer(prayer));
  }

  Future<void> _clearOverrideTime(BuildContext context, String prayer) async {
    final repo = ref.read(jamaahSettingsRepositoryProvider);
    final today = DateTime.now();
    await repo.saveOverrideTime(today, prayer, null);
    _showReminderUpdateWarning(await _reschedulePrayer(prayer));
  }

  Future<PrayerNotificationRescheduleOutcome> _reschedulePrayer(String prayer) {
    return runPrayerWindowReschedule(() async {
      final settings = await ref.read(prayerTimeSettingsProvider.future);
      final rules = await ref
          .read(reminderRepositoryProvider)
          .getPrayerRelativeRules();
      final jamaah = await ref
          .read(jamaahSettingsRepositoryProvider)
          .getJamaahSettings();
      return ref
          .read(prayerNotificationSchedulerProvider)
          .rescheduleJamaahRemindersForPrayer(
            prayer: prayer,
            settings: settings,
            jamaahSettings: jamaah,
            prayerRelativeRules: rules,
          );
    });
  }

  void _showReminderUpdateWarning(PrayerNotificationRescheduleOutcome outcome) {
    if (!outcome.hasPartialFailure || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).prayerSettingsSavedReminderUpdateFailed,
        ),
      ),
    );
  }
}

class _OffsetSelector extends StatelessWidget {
  const _OffsetSelector({
    required this.selectedOffset,
    required this.onSelected,
  });

  final int selectedOffset;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final offsets = [0, 5, 10, 15, 20, 30, 45, 60];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: offsets.map((minutes) {
          final isSelected = selectedOffset == minutes;
          final label = minutes == 0
              ? l10n.none
              : '$minutes ${l10n.minuteShort}';

          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onSelected(minutes),
                borderRadius: BorderRadius.circular(8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? tokens.primaryAccent
                        : tokens.elevatedCardBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? tokens.primaryAccent
                          : tokens.borderStrongColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: isSelected
                          ? tokens.pageBackground
                          : tokens.textSecondary,
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _AlertStyleSelector extends StatelessWidget {
  const _AlertStyleSelector({
    required this.selectedMode,
    required this.onSelected,
  });

  final DeliveryMode selectedMode;
  final ValueChanged<DeliveryMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final options = [
      (
        mode: DeliveryMode.silentNotification,
        label: l10n.reminderDeliverySilentTitle,
        icon: Icons.notifications_none_rounded,
      ),
      (
        mode: DeliveryMode.gentleBeep,
        label: l10n.reminderDeliveryGentleTitle,
        icon: Icons.notifications_active_rounded,
      ),
      (
        mode: DeliveryMode.strongAlarm,
        label: l10n.reminderDeliveryStrongTitle,
        icon: Icons.alarm_rounded,
      ),
    ];

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: options.map((opt) {
        final isSelected = selectedMode == opt.mode;

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onSelected(opt.mode),
            borderRadius: BorderRadius.circular(8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? tokens.primaryAccent
                    : tokens.elevatedCardBackground,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected
                      ? tokens.primaryAccent
                      : tokens.borderStrongColor.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    opt.icon,
                    size: 13,
                    color: isSelected
                        ? tokens.pageBackground
                        : tokens.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    opt.label,
                    style: TextStyle(
                      color: isSelected
                          ? tokens.pageBackground
                          : tokens.textSecondary,
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
