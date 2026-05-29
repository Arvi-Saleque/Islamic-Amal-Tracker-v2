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
import 'widgets/reminder_preset_carousel.dart';
import 'widgets/reminder_filter_rail.dart';
import 'widgets/reminder_launchpad_empty_state.dart';
import 'widgets/reminder_permission_banner.dart';
import 'widgets/reminder_reliability_card.dart';
import 'widgets/more_presets_sheet.dart';
import 'widgets/reminder_schedule_helpers.dart';

import 'widgets/core_reminder_dock.dart';
import 'widgets/smart_suggestions_section.dart';
import '../../prayer/presentation/jamaah_settings_panel.dart';

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final rules = ref.watch(allRemindersProvider);
    final hasPermission = ref.watch(notificationPermissionProvider);
    final hasExactAlarm = ref.watch(exactAlarmPermissionProvider);
    final hasFullScreenIntent = ref.watch(fullScreenIntentPermissionProvider);
    final activeCount = ref.watch(activeRemindersCountProvider);
    final todayCount = ref.watch(todayRemindersCountProvider);
    final nextReminderAsync = ref.watch(nextReminderProvider);
    final nextReminder = nextReminderAsync.value;
    final suggestionPresets = ref.watch(suggestionPresetsProvider);
    ref.watch(reminderCategoriesBootstrapProvider);

    final hasActiveStrongAlarm =
        rules.asData?.value.any(
          (r) =>
              r.isEnabled && r.deliveryMode == DeliveryMode.strongAlarm.value,
        ) ??
        false;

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
        title: l10n.noorReminderHubTitle,
        subtitle: l10n.noorReminderHubSubtitle,
        icon: Icons.notifications_active_rounded,
        accent: tokens.primaryAccent,
        trailing: const SizedBox.shrink(),
      ),
      children: [
        ReminderHeroPanel(
          activeCount: activeCount,
          todayCount: todayCount,
          notificationsEnabled: hasPermission,
          hasExactAlarm: hasExactAlarm,
          nextReminder: nextReminder,
          onNewReminder: () => _openNewReminderFlow(context: context, ref: ref),
          onQuickPresets: () => _openQuickPresets(context, ref),
        ),

        const SizedBox(height: AppSpacing.xl),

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
        ] else if (!hasExactAlarm) ...[
          ReminderPermissionBanner(
            title: l10n.exactAlarmPermissionTitle,
            subtitle: l10n.exactAlarmPermissionSubtitle,
            icon: Icons.alarm_off_rounded,
            accent: tokens.warningColor,
            onTap: () => ref
                .read(exactAlarmPermissionProvider.notifier)
                .requestPermission(),
          ),
          const SizedBox(height: AppSpacing.lg),
        ] else if (!hasFullScreenIntent && hasActiveStrongAlarm) ...[
          ReminderPermissionBanner(
            title: l10n.fullScreenIntentPermissionTitle,
            subtitle: l10n.fullScreenIntentPermissionSubtitle,
            icon: Icons.screen_lock_portrait_rounded,
            accent: tokens.warningColor,
            onTap: () => ref
                .read(fullScreenIntentPermissionProvider.notifier)
                .requestPermission(),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],

        if (rules.hasValue && ref.watch(prayerTimeSettingsProvider).hasValue)
          if ((rules.value?.any((r) {
                    if (!r.isEnabled || r.deletedAt != null) return false;
                    final st = r.scheduleType;
                    return st == ReminderScheduleType.beforePrayer.value ||
                        st == ReminderScheduleType.afterPrayer.value ||
                        st == ReminderScheduleType.beforePrayerStart.value ||
                        st == ReminderScheduleType.afterPrayerStart.value ||
                        st == ReminderScheduleType.beforePrayerEnd.value ||
                        st == ReminderScheduleType.beforeJamaah.value ||
                        st == ReminderScheduleType.afterJamaah.value ||
                        st == 'before_prayer' ||
                        st == 'after_prayer' ||
                        st == 'before_prayer_start' ||
                        st == 'after_prayer_start' ||
                        st == 'before_prayer_end' ||
                        st == 'before_jamaah' ||
                        st == 'after_jamaah' ||
                        r.targetType == ReminderTargetType.prayer.value;
                  }) ??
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

        const ReminderReliabilityCard(),
        const SizedBox(height: AppSpacing.lg),

        const CoreReminderDock(),

        const SmartSuggestionsSection(),

        const JamaahSettingsPanel(),

        const SizedBox(height: AppSpacing.xl),

        if (suggestionPresets.isNotEmpty) ...[
          ReminderPresetCarousel(
            presets: suggestionPresets,
            onPresetTap: (preset) =>
                _handleSuggestionPresetTap(context, ref, preset),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],

        const ReminderFilterRail(),
        const SizedBox(height: AppSpacing.md),

        rules.when(
          loading: () => PremiumLoadingCard(accentColor: tokens.primaryAccent),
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
                accentColor: tokens.primaryAccent,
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
      mode:
          preset.scheduleType == ReminderScheduleType.beforePrayer ||
              preset.scheduleType == ReminderScheduleType.beforePrayerStart
          ? ReminderMode.beforePrayerStart
          : (preset.scheduleType == ReminderScheduleType.afterPrayer ||
                    preset.scheduleType == ReminderScheduleType.afterPrayerStart
                ? ReminderMode.afterPrayerStart
                : ReminderMode.fixedTime),
      anchorPrayer: preset.prayerAnchor ?? 'fajr',
      offsetMinutes: preset.offsetMinutes ?? 15,
      saving: false,
      deliveryMode: DeliveryMode.gentleBeep,
      snoozePolicy: SnoozePolicy.disabled,
      vibrationEnabled: true,
    );

    final l10n = AppLocalizations.of(context);
    final presetTitle = getLocalizedReminderTitle(
      context,
      preset.titleKey,
      preset.titleKey,
    );
    final presetNote =
        getLocalizedReminderNote(
          context,
          preset.defaultNoteKey,
          preset.defaultNoteKey,
        ) ??
        '';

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

    final presetTitle = getLocalizedReminderTitle(
      context,
      preset.titleKey,
      preset.titleKey,
    );
    final presetNote =
        getLocalizedReminderNote(
          context,
          preset.defaultNoteKey,
          preset.defaultNoteKey,
        ) ??
        '';
    final tokens = context.tokens;
    final accent = tokens.trackerAccentForToken(preset.colorToken);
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
