import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/presentation/prayer_times_card.dart';
import '../../../core/utils/id_generator_provider.dart';
import 'providers/reminders_providers.dart';
import 'reminder_sheet.dart';
import 'widgets/choose_reminder_target_sheet.dart';
import 'widgets/custom_reminder_composer.dart';
import 'widgets/reminders_list.dart';

import '../data/reminder_category_repository.dart';
import '../data/reminder_presets.dart';
import 'widgets/preset_reminder_preview_sheet.dart';
import 'controllers/reminder_sheet_submit_controller.dart';
import 'models/reminder_form_state.dart';
import 'models/reminder_mode.dart';

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final rules = ref.watch(allRemindersProvider);
    final hasPermission = ref.watch(notificationPermissionProvider);
    final activeCount = ref.watch(activeRemindersCountProvider);
    final todayCount = ref.watch(todayRemindersCountProvider);
    final prayerLinkedCount = ref.watch(prayerLinkedRemindersCountProvider);
    final nextReminder = ref.watch(nextReminderProvider);
    final filter = ref.watch(remindersFilterProvider);

    return PremiumPageScaffold(
      header: PremiumScreenHeader(
        title: l10n.reminders,
        subtitle: l10n.remindersSubtitle,
        icon: Icons.notifications_rounded,
        accent: tokens.settingsAccent,
        trailing: PremiumPillButton(
          label: l10n.newReminder,
          leadingIcon: Icons.add_rounded,
          accentColor: tokens.settingsAccent,
          onPressed: () => _openNewReminderFlow(context: context, ref: ref),
        ),
      ),
      children: [
        if (!hasPermission)
          PremiumActionCard(
            title: l10n.notificationsBlocked,
            subtitle: l10n.reminderBlocked,
            icon: Icons.notifications_off_rounded,
            accent: tokens.dangerColor,
            onTap: () => ref
                .read(notificationPermissionProvider.notifier)
                .requestPermission(),
          )
        else
          PremiumInfoStrip(
            icon: Icons.notifications_active_rounded,
            accent: tokens.successColor,
            child: Text(
              l10n.notificationsReady,
              style: TextStyle(
                color: tokens.successColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

        if (rules.hasValue && ref.watch(prayerTimeSettingsProvider).hasValue)
          if ((rules.value?.any(
                    (r) =>
                        r.scheduleType ==
                            ReminderScheduleType.beforePrayer.value ||
                        r.scheduleType ==
                            ReminderScheduleType.afterPrayer.value,
                  ) ??
                  false) &&
              !(ref.watch(prayerTimeSettingsProvider).value?.hasLocation ??
                  false)) ...[
            const SizedBox(height: AppSpacing.sm),
            PremiumActionCard(
              title: l10n.prayerSettings,
              subtitle: l10n.prayerTimeWarning,
              icon: Icons.location_off_rounded,
              accent: tokens.dangerColor,
              onTap: () => showPrayerTimeSettings(context),
            ),
          ],

        const SizedBox(height: AppSpacing.lg),

        Row(
          children: [
            Expanded(
              child: _StatBox(
                title: l10n.activeReminders,
                value: '$activeCount',
                accent: tokens.settingsAccent,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatBox(
                title: l10n.scheduledToday,
                value: '$todayCount',
                accent: tokens.amal,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatBox(
                title: l10n.prayerLinked,
                value: '$prayerLinkedCount',
                accent: tokens.prayer,
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.xl),

        PremiumSectionTitle(label: l10n.nextReminder),
        const SizedBox(height: AppSpacing.sm),
        if (nextReminder != null)
          _NextReminderCard(reminder: nextReminder)
        else
          PremiumCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                PremiumRoundIconBadge(
                  icon: Icons.access_time_rounded,
                  accent: tokens.textMuted,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    l10n.noNextReminder,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: AppSpacing.xl),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                label: l10n.allFilter,
                filter: RemindersFilter.all,
                current: filter,
              ),
              const SizedBox(width: AppSpacing.sm),
              _FilterChip(
                label: l10n.trackerFilter,
                filter: RemindersFilter.tracker,
                current: filter,
                accent: tokens.amal,
              ),
              const SizedBox(width: AppSpacing.sm),
              _FilterChip(
                label: l10n.prayerFilter,
                filter: RemindersFilter.prayer,
                current: filter,
                accent: tokens.prayer,
              ),
              const SizedBox(width: AppSpacing.sm),
              _FilterChip(
                label: l10n.duaFilter,
                filter: RemindersFilter.dua,
                current: filter,
                accent: tokens.dua,
              ),
              const SizedBox(width: AppSpacing.sm),
              _FilterChip(
                label: l10n.customFilter,
                filter: RemindersFilter.custom,
                current: filter,
                accent: tokens.primaryAccent,
              ),
              const SizedBox(width: AppSpacing.sm),
              _FilterChip(
                label: l10n.todayFilter,
                filter: RemindersFilter.today,
                current: filter,
                accent: tokens.settingsAccent,
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        rules.when(
          loading: () => PremiumLoadingCard(accentColor: tokens.settingsAccent),
          error: (e, _) => PremiumErrorCard(
            message: '${l10n.errorLoadingReminders}: ${e.toString()}',
          ),
          data: (items) {
            final displayItems = ref.watch(filteredRemindersProvider);
            if (displayItems.isEmpty) {
              return PremiumEmptyState(
                icon: Icons.notifications_none_outlined,
                title: l10n.noRemindersYet,
                body: l10n.noRemindersDescription,
                accentColor: tokens.settingsAccent,
                action: PremiumPillButton(
                  label: l10n.newReminder,
                  leadingIcon: Icons.add_rounded,
                  accentColor: tokens.settingsAccent,
                  onPressed: () =>
                      _openNewReminderFlow(context: context, ref: ref),
                ),
              );
            }
            return RemindersList(rules: displayItems);
          },
        ),

        if (rules.asData?.value.isEmpty ?? false) ...[
          const SizedBox(height: AppSpacing.xl),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md, left: 4),
            child: Text(
              l10n.quickPresets,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
          ),
          ...reminderPresets.take(6).map((preset) {
            final accent = _getColorFromToken(tokens, preset.colorToken);
            final icon = _getIconFromKey(preset.iconKey);
            final title = _getLocalizedPresetTitle(l10n, preset.titleKey);
            final subtitle = _getLocalizedPresetSubtitle(
              l10n,
              preset.subtitleKey,
            );

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: PremiumActionCard(
                title: title,
                subtitle: subtitle,
                icon: icon,
                accent: accent,
                onTap: () => _handleSuggestionPresetTap(context, ref, preset),
              ),
            );
          }),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.title,
    required this.value,
    required this.accent,
  });

  final String title;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.md,
        horizontal: 4,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFamily: 'HindSiliguri',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends ConsumerWidget {
  const _FilterChip({
    required this.label,
    required this.filter,
    required this.current,
    this.accent,
  });

  final String label;
  final RemindersFilter filter;
  final RemindersFilter current;
  final Color? accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final isSelected = filter == current;
    final color = accent ?? tokens.settingsAccent;

    return GestureDetector(
      onTap: () => ref.read(remindersFilterProvider.notifier).setFilter(filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : tokens.borderColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? color : tokens.textSecondary,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _NextReminderCard extends StatelessWidget {
  const _NextReminderCard({required this.reminder});

  final ReminderRule reminder;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final summary = reminderSummary(context, reminder);

    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      accent: tokens.settingsAccent,
      child: Row(
        children: [
          PremiumRoundIconBadge(
            icon: Icons.timer_outlined,
            accent: tokens.settingsAccent,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder.title,
                  style: textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (summary.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    summary,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _openNewReminderFlow({
  required BuildContext context,
  required WidgetRef ref,
  ReminderTargetType? initialType,
  String? initialSearchQuery,
}) async {
  final result = await showDialog<ChooseReminderTargetResult>(
    context: context,
    barrierDismissible: true,
    builder: (_) => ChooseReminderTargetSheet(
      initialType: initialType,
      initialSearchQuery: initialSearchQuery,
    ),
  );

  if (result == null) return;

  if (result.presetSavedDirectly) {
    if (context.mounted) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.reminderSavedSuccess),
          backgroundColor: context.tokens.settingsAccent,
        ),
      );
    }
    return;
  }

  if (result.targetType == null && !result.openComposer) return;

  if (result.openComposer) {
    final composerResult = await showDialog<CustomReminderComposerResult>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const CustomReminderComposer(),
    );

    if (!context.mounted || composerResult == null) return;

    final targetId = ref.read(idGeneratorProvider).newId();
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ReminderSheet(
        targetType: ReminderTargetType.custom,
        targetId: targetId,
        title: composerResult.title,
        accentColor: composerResult.accentColor,
        icon: composerResult.icon,
        note: composerResult.note,
        categoryId: composerResult.categoryId,
      ),
    );
  } else {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ReminderSheet(
        targetType: result.targetType!,
        targetId: result.targetId!,
        title: result.title!,
        accentColor: result.accentColor!,
        icon: result.icon!,
        note: result.note,
        categoryId: result.categoryId,
        initialScheduleType: result.initialScheduleType,
        initialHour: result.initialHour,
        initialMinute: result.initialMinute,
        initialPrayerAnchor: result.initialPrayerAnchor,
        initialOffsetMinutes: result.initialOffsetMinutes,
        initialWeekdays: result.initialWeekdays,
      ),
    );
  }
}

Color _getColorFromToken(AppThemeTokens tokens, String? colorToken) {
  return switch (colorToken) {
    'settings' => tokens.settingsAccent,
    'prayer' => tokens.prayer,
    'amal' => tokens.amal,
    'dua' => tokens.dua,
    'reading' => tokens.primaryAccent,
    _ => tokens.settingsAccent,
  };
}

IconData _getIconFromKey(String? iconKey) {
  return switch (iconKey) {
    'mosque_rounded' => Icons.mosque_rounded,
    'restaurant_rounded' => Icons.restaurant_rounded,
    'wb_sunny_rounded' => Icons.wb_sunny_rounded,
    'brightness_5_rounded' => Icons.brightness_5_rounded,
    'nights_stay_rounded' => Icons.nights_stay_rounded,
    'menu_book_rounded' => Icons.menu_book_rounded,
    'auto_stories_rounded' => Icons.auto_stories_rounded,
    'favorite_rounded' => Icons.favorite_rounded,
    'volunteer_activism_rounded' => Icons.volunteer_activism_rounded,
    _ => Icons.notifications_none_outlined,
  };
}

String _getLocalizedPresetTitle(AppLocalizations l10n, String titleKey) {
  return switch (titleKey) {
    'tahajjudReminder' => l10n.tahajjudReminder,
    'suhurReminder' => l10n.suhurReminder,
    'chashtDuhaReminder' => l10n.chashtDuhaReminder,
    'morningAzkarReminder' => l10n.morningAzkarReminder,
    'eveningAzkarReminder' => l10n.eveningAzkarReminder,
    'fridaySurahKahfReminder' => l10n.fridaySurahKahfReminder,
    'dailyQuranReminder' => l10n.dailyQuranReminder,
    'istighfarReminder' => l10n.istighfarReminder,
    'salawatReminder' => l10n.salawatReminder,
    'sadaqahReminder' => l10n.sadaqahReminder,
    _ => titleKey,
  };
}

String _getLocalizedPresetSubtitle(AppLocalizations l10n, String subtitleKey) {
  return switch (subtitleKey) {
    'tahajjudReminderSubtitle' => l10n.tahajjudReminderSubtitle,
    'suhurReminderSubtitle' => l10n.suhurReminderSubtitle,
    'chashtDuhaReminderSubtitle' => l10n.chashtDuhaReminderSubtitle,
    'morningAzkarReminderSubtitle' => l10n.morningAzkarReminderSubtitle,
    'eveningAzkarReminderSubtitle' => l10n.eveningAzkarReminderSubtitle,
    'fridaySurahKahfReminderSubtitle' => l10n.fridaySurahKahfReminderSubtitle,
    'dailyQuranReminderSubtitle' => l10n.dailyQuranReminderSubtitle,
    'istighfarReminderSubtitle' => l10n.istighfarReminderSubtitle,
    'salawatReminderSubtitle' => l10n.salawatReminderSubtitle,
    'sadaqahReminderSubtitle' => l10n.sadaqahReminderSubtitle,
    _ => subtitleKey,
  };
}

String _getLocalizedPresetNote(AppLocalizations l10n, String noteKey) {
  return switch (noteKey) {
    'tahajjudReminderNote' => l10n.tahajjudReminderNote,
    'suhurReminderNote' => l10n.suhurReminderNote,
    'chashtDuhaReminderNote' => l10n.chashtDuhaReminderNote,
    'morningAzkarReminderNote' => l10n.morningAzkarReminderNote,
    'eveningAzkarReminderNote' => l10n.eveningAzkarReminderNote,
    'fridaySurahKahfReminderNote' => l10n.fridaySurahKahfReminderNote,
    'dailyQuranReminderNote' => l10n.dailyQuranReminderNote,
    'istighfarReminderNote' => l10n.istighfarReminderNote,
    'salawatReminderNote' => l10n.salawatReminderNote,
    'sadaqahReminderNote' => l10n.sadaqahReminderNote,
    _ => noteKey,
  };
}

Future<void> _handleSuggestionPresetTap(
  BuildContext context,
  WidgetRef ref,
  ReminderPreset preset,
) async {
  final result = await showDialog<PresetReminderPreviewResult>(
    context: context,
    barrierDismissible: true,
    builder: (_) => PresetReminderPreviewSheet(preset: preset),
  );

  if (!context.mounted || result == null) return;

  if (result.saveDirectly) {
    // 1. Ensure Worship category exists
    final categoryRepo = ref.read(reminderCategoryRepositoryProvider);
    await categoryRepo.ensureDefaultReminderCategories();
    final categories = await categoryRepo.getReminderCategories();
    final worshipCategory = categories.firstWhere(
      (c) => c.name.toLowerCase() == preset.categoryName.toLowerCase(),
      orElse: () => categories.first,
    );

    // 2. Generate targetId
    final targetId = ref.read(idGeneratorProvider).newId();

    // 3. Construct form state
    final defaultHour = preset.defaultHour ?? 9;
    final defaultMinute = preset.defaultMinute ?? 0;
    final form = ReminderFormState(
      selectedTime: TimeOfDay(hour: defaultHour, minute: defaultMinute),
      selectedDays: preset.weekdays?.toSet() ?? <int>{},
      mode: preset.scheduleType == ReminderScheduleType.beforePrayer
          ? ReminderMode.beforePrayer
          : (preset.scheduleType == ReminderScheduleType.afterPrayer
                ? ReminderMode.afterPrayer
                : ReminderMode.fixedTime),
      anchorPrayer: preset.prayerAnchor ?? 'fajr',
      offsetMinutes: preset.offsetMinutes ?? 15,
      saving: false,
    );

    final l10n = AppLocalizations.of(context);
    final presetTitle = _getLocalizedPresetTitle(l10n, preset.titleKey);
    final presetNote = _getLocalizedPresetNote(l10n, preset.defaultNoteKey);

    final submitResult = await ReminderSheetSubmitController(ref).save(
      form: form,
      targetType: ReminderTargetType.custom,
      targetId: targetId,
      title: presetTitle,
      note: presetNote,
      categoryId: worshipCategory.id,
    );

    if (context.mounted) {
      if (submitResult == ReminderSubmitResult.saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.reminderSavedSuccess),
            backgroundColor: context.tokens.settingsAccent,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.notificationsBlocked),
            backgroundColor: context.tokens.dangerColor,
          ),
        );
      }
    }
  } else if (result.editSchedule) {
    final categoryRepo = ref.read(reminderCategoryRepositoryProvider);
    await categoryRepo.ensureDefaultReminderCategories();
    final categories = await categoryRepo.getReminderCategories();
    final worshipCategory = categories.firstWhere(
      (c) => c.name.toLowerCase() == preset.categoryName.toLowerCase(),
      orElse: () => categories.first,
    );

    final l10n = AppLocalizations.of(context);
    final presetTitle = _getLocalizedPresetTitle(l10n, preset.titleKey);
    final presetNote = _getLocalizedPresetNote(l10n, preset.defaultNoteKey);
    final tokens = context.tokens;
    final accent = _getColorFromToken(tokens, preset.colorToken);
    final icon = _getIconFromKey(preset.iconKey);

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ReminderSheet(
        targetType: ReminderTargetType.custom,
        targetId: ref.read(idGeneratorProvider).newId(),
        title: presetTitle,
        accentColor: accent,
        icon: icon,
        note: presetNote,
        categoryId: worshipCategory.id,
        initialScheduleType: preset.scheduleType.value,
        initialHour: preset.defaultHour,
        initialMinute: preset.defaultMinute,
        initialPrayerAnchor: preset.prayerAnchor,
        initialOffsetMinutes: preset.offsetMinutes,
        initialWeekdays: preset.weekdays,
      ),
    );
  }
}
