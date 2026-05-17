import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../prayer/data/prayer_notification_scheduler.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../data/reminder_notification_service.dart';
import '../data/reminder_repository.dart';

enum _ReminderMode { fixedTime, beforePrayer, afterPrayer }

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
  late _ReminderMode _mode;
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
      'before_prayer' => _ReminderMode.beforePrayer,
      'after_prayer' => _ReminderMode.afterPrayer,
      _ => _ReminderMode.fixedTime,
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
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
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
            // ── Scrollable content ────────────────────────────────────────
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
                    // ── Mode selector ───────────────────────────────────────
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
                          selected: _mode == _ReminderMode.fixedTime,
                          accent: widget.accentColor,
                          onSelected: (_) =>
                              setState(() => _mode = _ReminderMode.fixedTime),
                        ),
                        PremiumCategoryChip(
                          label: l10n.beforePrayer,
                          selected: _mode == _ReminderMode.beforePrayer,
                          accent: widget.accentColor,
                          onSelected: (_) => setState(
                            () => _mode = _ReminderMode.beforePrayer,
                          ),
                        ),
                        PremiumCategoryChip(
                          label: l10n.afterPrayer,
                          selected: _mode == _ReminderMode.afterPrayer,
                          accent: widget.accentColor,
                          onSelected: (_) =>
                              setState(() => _mode = _ReminderMode.afterPrayer),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (_mode == _ReminderMode.fixedTime) ...[
                      // ── Fixed-time controls ─────────────────────────────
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
                          for (
                            var day = DateTime.monday;
                            day <= DateTime.sunday;
                            day++
                          )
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
                    ] else ...[
                      // ── Prayer-relative controls ─────────────────────────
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
                          for (final key in _prayerKeys)
                            PremiumCategoryChip(
                              label: _prayerChipLabel(context, key),
                              selected: _anchorPrayer == key,
                              accent: widget.accentColor,
                              onSelected: (_) =>
                                  setState(() => _anchorPrayer = key),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.offsetMinutes(_offsetMinutes),
                              style: textTheme.titleSmall?.copyWith(
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _offsetMinutes.toDouble(),
                        min: 0,
                        max: 60,
                        divisions: 12,
                        label: l10n.offsetMinutes(_offsetMinutes),
                        activeColor: widget.accentColor,
                        onChanged: (v) =>
                            setState(() => _offsetMinutes = v.round()),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ),
            // ── Sticky bottom buttons ─────────────────────────────────────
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

    if (_mode == _ReminderMode.fixedTime) {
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
      final scheduleType = _mode == _ReminderMode.beforePrayer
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

      // Schedule immediately for today + tomorrow so it fires without
      // waiting for the next app-start rolling window.
      try {
        final settings = await ref.read(prayerTimeSettingsProvider.future);
        if (settings.hasLocation) {
          await ref
              .read(prayerNotificationSchedulerProvider)
              .scheduleRuleForDays(rule, settings);
        }
      } catch (_) {
        // Best-effort — rolling window will pick it up next app start.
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

  String _prayerChipLabel(BuildContext context, String key) {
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

  final dayText = days.map((day) => _weekdayLabel(context, day)).join(', ');
  return '$timeText - $dayText';
}

String _weekdayLabel(BuildContext context, int weekday) {
  final labels = MaterialLocalizations.of(context).narrowWeekdays;
  return labels[weekday % DateTime.daysPerWeek];
}
