import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

import 'widgets/reminder_hero_panel.dart';
import 'widgets/reminder_metric_dock.dart';
import 'widgets/next_reminder_focus_card.dart';
import 'widgets/reminder_preset_carousel.dart';
import 'widgets/reminder_filter_rail.dart';
import 'widgets/reminder_launchpad_empty_state.dart';
import 'widgets/reminder_permission_banner.dart';
import 'widgets/more_presets_sheet.dart';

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
    final customCount = ref.watch(customRemindersCountProvider);
    final nextReminder = ref.watch(nextReminderProvider);
    ref.watch(reminderCategoriesBootstrapProvider);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PremiumPageScaffold(
      background: IgnorePointer(
        ignoring: true,
        child: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.8, -0.6),
              radius: 1.2,
              colors: [
                tokens.primaryAccent.withValues(alpha: isDark ? 0.08 : 0.04),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
      header: PremiumScreenHeader(
        title: l10n.reminders,
        subtitle: l10n.remindersSubtitle,
        icon: Icons.notifications_rounded,
        accent: tokens.settingsAccent,
        trailing: const SizedBox.shrink(),
      ),
      children: [
        ReminderHeroPanel(
          activeCount: activeCount,
          todayCount: todayCount,
          notificationsEnabled: hasPermission,
          nextReminder: nextReminder,
          onNewReminder: () => _openNewReminderFlow(context: context, ref: ref),
          onQuickPresets: () => _openQuickPresets(context, ref),
        ),

        const SizedBox(height: AppSpacing.lg),

        if (!hasPermission) ...[
          ReminderPermissionBanner(
            title: l10n.notificationsBlocked,
            subtitle: l10n.reminderBlocked,
            icon: Icons.notifications_off_rounded,
            accent: tokens.dangerColor,
            onTap: () => ref
                .read(notificationPermissionProvider.notifier)
                .requestPermission(),
          ),
          const SizedBox(height: AppSpacing.lg),
        ] else if (rules.asData?.value.isNotEmpty ?? false) ...[
          ReminderPermissionBanner(
            title: l10n.notificationsReady,
            subtitle: '',
            icon: Icons.notifications_active_rounded,
            accent: tokens.successColor,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],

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
            ReminderPermissionBanner(
              title: l10n.prayerSettings,
              subtitle: l10n.prayerTimeWarning,
              icon: Icons.location_off_rounded,
              accent: tokens.warningColor,
              onTap: () => showPrayerTimeSettings(context),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

        ReminderMetricDock(
          activeCount: activeCount,
          todayCount: todayCount,
          prayerLinkedCount: prayerLinkedCount,
          customCount: customCount,
        ),

        const SizedBox(height: AppSpacing.xl),

        if (nextReminder != null) ...[
          NextReminderFocusCard(reminder: nextReminder),
          const SizedBox(height: AppSpacing.xl),
        ],

        if (rules.asData?.value.isNotEmpty ?? false) ...[
          ReminderPresetCarousel(
            presets: reminderPresets.take(6).toList(),
            onPresetTap: (preset) =>
                _handleSuggestionPresetTap(context, ref, preset),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],

        const ReminderFilterRail(),
        const SizedBox(height: AppSpacing.md),

        rules.when(
          loading: () => PremiumLoadingCard(accentColor: tokens.settingsAccent),
          error: (e, _) => PremiumErrorCard(
            message: '${l10n.errorLoadingReminders}: ${e.toString()}',
          ),
          data: (items) {
            final displayItems = ref.watch(filteredRemindersProvider);
            if (displayItems.isEmpty && items.isEmpty) {
              return ReminderLaunchpadEmptyState(
                onCreatePressed: () =>
                    _openNewReminderFlow(context: context, ref: ref),
                onBrowsePresetsPressed: () => _openQuickPresets(context, ref),
                onPresetTap: (preset) =>
                    _handleSuggestionPresetTap(context, ref, preset),
              );
            } else if (displayItems.isEmpty) {
              return PremiumEmptyState(
                icon: Icons.search_off_rounded,
                title: l10n.noItemsFound,
                body: l10n.noRemindersDescription,
                accentColor: tokens.settingsAccent,
              );
            }
            return RemindersList(rules: displayItems);
          },
        ),

        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

Future<void> _openQuickPresets(BuildContext context, WidgetRef ref) async {
  final result = await showDialog<ChooseReminderTargetResult>(
    context: context,
    barrierDismissible: true,
    builder: (_) => const MorePresetsSheet(),
  );

  if (result == null || !context.mounted) return;

  if (result.presetSavedDirectly) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.reminderSavedSuccess),
        backgroundColor: context.tokens.settingsAccent,
      ),
    );
    return;
  }

  if (result.targetType != null) {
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
  if (!context.mounted) return;

  if (result.presetSavedDirectly) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.reminderSavedSuccess),
        backgroundColor: context.tokens.settingsAccent,
      ),
    );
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
    final categoryRepo = ref.read(reminderCategoryRepositoryProvider);
    await categoryRepo.ensureDefaultReminderCategories();
    final categories = await categoryRepo.getReminderCategories();
    final worshipCategory = categories.firstWhere(
      (c) => c.name.toLowerCase() == preset.categoryName.toLowerCase(),
      orElse: () => categories.first,
    );
    if (!context.mounted) return;

    final targetId = ref.read(idGeneratorProvider).newId();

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
    if (!context.mounted) return;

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
