import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/id_generator_provider.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reminder_category_repository.dart';
import '../../data/reminder_presets.dart';
import '../controllers/reminder_sheet_submit_controller.dart';
import '../models/reminder_form_state.dart';
import '../models/reminder_mode.dart';
import 'choose_reminder_target_sheet.dart'; // For ChooseReminderTargetResult
import 'preset_reminder_preview_sheet.dart';

class MorePresetsSheet extends ConsumerWidget {
  const MorePresetsSheet({super.key});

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

  String _getLocalizedPresetSubtitle(
    AppLocalizations l10n,
    String subtitleKey,
  ) {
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

  String _getScheduleSummary(
    BuildContext context,
    AppLocalizations l10n,
    ReminderPreset preset,
  ) {
    if (preset.scheduleType == ReminderScheduleType.beforePrayer) {
      final prayer = preset.prayerAnchor ?? 'fajr';
      final localizedPrayer = _getLocalizedPrayer(context, l10n, prayer);
      return l10n.localeName.startsWith('bn')
          ? '${preset.offsetMinutes} মিনিট পূর্বে ($localizedPrayer)'
          : '${preset.offsetMinutes} minutes before $localizedPrayer';
    } else if (preset.scheduleType == ReminderScheduleType.afterPrayer) {
      final prayer = preset.prayerAnchor ?? 'fajr';
      final localizedPrayer = _getLocalizedPrayer(context, l10n, prayer);
      return l10n.localeName.startsWith('bn')
          ? '${preset.offsetMinutes} মিনিট পর ($localizedPrayer)'
          : '${preset.offsetMinutes} minutes after $localizedPrayer';
    } else {
      final hour = preset.defaultHour ?? 9;
      final minute = preset.defaultMinute ?? 0;
      final time = TimeOfDay(hour: hour, minute: minute);
      return time.format(context);
    }
  }

  String _getLocalizedPrayer(
    BuildContext context,
    AppLocalizations l10n,
    String prayerKey,
  ) {
    return switch (prayerKey.toLowerCase()) {
      'fajr' => l10n.prayerFajr,
      'dhuhr' => l10n.prayerDhuhr,
      'asr' => l10n.prayerAsr,
      'maghrib' => l10n.prayerMaghrib,
      'isha' => l10n.prayerIsha,
      _ => prayerKey,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    // Grouping
    final nightEarly = reminderPresets.where(
      (p) => p.id == 'tahajjud' || p.id == 'suhur',
    );
    final prayerAdjacent = reminderPresets.where(
      (p) =>
          p.id == 'morning_azkar' ||
          p.id == 'evening_azkar' ||
          p.id == 'chasht_duha',
    );
    final quranDhikr = reminderPresets.where(
      (p) =>
          p.id == 'daily_quran' ||
          p.id == 'friday_surah_kahf' ||
          p.id == 'istighfar' ||
          p.id == 'salawat',
    );
    final goodDeeds = reminderPresets.where((p) => p.id == 'sadaqah');

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
      ),
      backgroundColor: tokens.pageBackground,
      surfaceTintColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
              decoration: BoxDecoration(
                color: tokens.headerBackground,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(tokens.panelRadius),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.morePresets,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: tokens.textSecondary,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: tokens.dividerColor),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(context, l10n.nightAndEarlyMorning),
                    ...nightEarly.map(
                      (p) => _buildPresetCard(context, ref, p, l10n, tokens),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _buildSectionHeader(context, l10n.prayerAdjacent),
                    ...prayerAdjacent.map(
                      (p) => _buildPresetCard(context, ref, p, l10n, tokens),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _buildSectionHeader(context, l10n.quranAndDhikr),
                    ...quranDhikr.map(
                      (p) => _buildPresetCard(context, ref, p, l10n, tokens),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _buildSectionHeader(context, l10n.goodDeeds),
                    ...goodDeeds.map(
                      (p) => _buildPresetCard(context, ref, p, l10n, tokens),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: 4),
      child: Text(
        title,
        style: TextStyle(
          color: tokens.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildPresetCard(
    BuildContext context,
    WidgetRef ref,
    ReminderPreset preset,
    AppLocalizations l10n,
    AppThemeTokens tokens,
  ) {
    final accent = _getColorFromToken(tokens, preset.colorToken);
    final icon = _getIconFromKey(preset.iconKey);
    final title = _getLocalizedPresetTitle(l10n, preset.titleKey);
    final subtitle = _getLocalizedPresetSubtitle(l10n, preset.subtitleKey);
    final scheduleText = _getScheduleSummary(context, l10n, preset);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: PremiumListCard(
        leading: PremiumRoundIconBadge(icon: icon, accent: accent),
        title: title,
        subtitle: subtitle,
        accent: accent,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: tokens.borderColor),
          ),
          child: Text(
            scheduleText,
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        onTap: () => _handlePresetTap(context, ref, preset),
      ),
    );
  }

  Future<void> _handlePresetTap(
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
          // Close MorePresetsSheet and pass presetSavedDirectly to trigger parent pop
          Navigator.of(
            context,
          ).pop(ChooseReminderTargetResult(presetSavedDirectly: true));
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

      // Return ChooseReminderTargetResult to trigger parent opening sheet
      Navigator.of(context).pop(
        ChooseReminderTargetResult(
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
}
