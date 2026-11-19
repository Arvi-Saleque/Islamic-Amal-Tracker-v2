import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_preset.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/prayer_settings_localizer.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../routine_times/presentation/sleep_time.dart';
import '../../data/onboarding_preset_service.dart';
import '../models/onboarding_mode.dart';
import '../models/onboarding_starter_preset.dart';
import '../providers/onboarding_controller.dart';
import '../providers/onboarding_form_state.dart';
import '../widgets/onboarding_choice_card.dart';

class FinishStep extends ConsumerWidget {
  const FinishStep({
    required this.formState,
    required this.selectedLocaleCode,
    required this.selectedTheme,
    super.key,
  });

  final OnboardingFormState formState;
  final String? selectedLocaleCode;
  final AppThemePreset selectedTheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(prayerTimeSettingsProvider);

    return ListView(
      children: [
        Text(
          l10n.onboardingFinishReadyTitle,
          style: textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          l10n.onboardingFinishStartSmallMessage,
          style: textTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
            height: AppLineHeights.normal,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        _SummaryTile(
          icon: Icons.translate_rounded,
          title: l10n.onboardingSummaryLanguage,
          value: _languageLabel(selectedLocaleCode, l10n),
          accent: tokens.infoColor,
        ),
        const SizedBox(height: AppSpacing.md),
        _SummaryTile(
          icon: Icons.palette_outlined,
          title: l10n.onboardingSummaryTheme,
          value: _themeLabel(selectedTheme, l10n),
          accent: tokens.settingsAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        _SummaryTile(
          icon: Icons.location_on_outlined,
          title: l10n.onboardingSummaryLocation,
          value: settings.maybeWhen(
            data: (value) {
              if (!value.hasLocation) return l10n.onboardingNotSetYet;
              final label = value.locationLabel?.trim();
              return label == null || label.isEmpty
                  ? l10n.currentLocation
                  : label;
            },
            orElse: () => l10n.onboardingNotSetYet,
          ),
          accent: tokens.prayerAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        _SummaryTile(
          icon: Icons.mosque_outlined,
          title: l10n.onboardingSummaryPrayerRules,
          value: settings.maybeWhen(
            data: (value) => [
              PrayerSettingsLocalizer.madhabLabel(context, value.madhab),
              PrayerSettingsLocalizer.methodLabel(
                context,
                value.calculationMethod,
              ),
            ].join(' • '),
            orElse: () => l10n.onboardingNotSetYet,
          ),
          accent: tokens.prayerAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        _SummaryTile(
          icon: Icons.notifications_active_outlined,
          title: l10n.onboardingSummaryNotifications,
          value: formState.notificationsEnabled
              ? l10n.onboardingSummaryNotificationsEnabled
              : l10n.onboardingNotNow,
          accent: tokens.warningColor,
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          l10n.sleepTimeQuestion,
          style: textTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.sleepTimeBody,
          style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        const SleepTimeChips(),
        const SizedBox(height: AppSpacing.xl),
        _StarterChoice(formState: formState),
      ],
    );
  }
}

/// Start with the preset (shown in full, exactly what will be added) or with
/// an empty tracker.
class _StarterChoice extends ConsumerWidget {
  const _StarterChoice({required this.formState});

  final OnboardingFormState formState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final controller = ref.read(onboardingControllerProvider.notifier);
    final presetSelected = formState.mode != OnboardingMode.manual;
    final preset = formState.starterPreset;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.onboardingStarterChoiceTitle,
          style: textTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          key: const ValueKey('onboarding-starter-preset'),
          icon: Icons.auto_awesome_rounded,
          title: preset.label(l10n),
          description: preset.description(l10n),
          selected: presetSelected,
          onTap: () => controller.selectStarterPreset(preset),
          accent: tokens.amalAccent,
        ),
        if (presetSelected) ...[
          const SizedBox(height: AppSpacing.sm),
          _PresetPreview(preset: preset),
        ],
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          key: const ValueKey('onboarding-starter-manual'),
          icon: Icons.edit_note_rounded,
          title: l10n.onboardingStarterManualTitle,
          description: l10n.onboardingStarterManualDescription,
          selected: !presetSelected,
          onTap: () => controller.selectMode(OnboardingMode.manual),
          accent: tokens.settingsAccent,
        ),
      ],
    );
  }
}

class _PresetPreview extends StatelessWidget {
  const _PresetPreview({required this.preset});

  final OnboardingStarterPreset preset;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final items = onboardingPresetItems(preset, l10n);

    String detail(OnboardingPresetItem item) {
      if (item.section == TrackerSection.dhikr && item.targetValue != null) {
        final times = l10n.onboardingPresetTimes(
          AppTimeFormatter.localizeDigits(
            item.targetValue!.round().toString(),
            l10n.localeName,
          ),
        );
        // Tasbih after every prayer: "৩৩ বার · প্রতি নামাজের পর".
        return (item.routineSlots?.length ?? 0) >= 5
            ? '$times · ${l10n.onboardingPresetAfterEveryPrayer}'
            : times;
      }
      final slot = item.routineSlots?.firstOrNull;
      return switch (slot) {
        RoutineSlot.afterFajr => l10n.routineSlotAfterFajr,
        RoutineSlot.afterMaghrib => l10n.routineSlotAfterMaghrib,
        RoutineSlot.afterIsha => l10n.routineSlotAfterIsha,
        RoutineSlot.beforeSleep => l10n.routineSlotBeforeSleep,
        _ => '',
      };
    }

    Widget group(String title, Iterable<OnboardingPresetItem> groupItems) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final item in groupItems)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: tokens.amalAccent,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        item.title,
                        style: textTheme.bodyMedium?.copyWith(
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      detail(item),
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    return Container(
      key: const ValueKey('onboarding-preset-preview'),
      padding: EdgeInsets.all(tokens.cardPadding),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.onboardingPresetPreviewTitle,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          group(
            l10n.onboardingPresetGroupDhikr,
            items.where((item) => item.section == TrackerSection.dhikr),
          ),
          group(
            l10n.onboardingPresetGroupReading,
            items.where((item) => item.section == TrackerSection.reading),
          ),
          group(
            l10n.onboardingPresetGroupSurah,
            items.where((item) => item.section == TrackerSection.dailyAmal),
          ),
          Text(
            l10n.onboardingPresetNoReminders,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              height: AppLineHeights.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: EdgeInsets.all(tokens.cardPadding),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          accent.withValues(alpha: 0.08),
          tokens.cardBackground,
        ),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: Color.alphaBlend(
            accent.withValues(alpha: 0.20),
            tokens.borderColor,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: accent, size: AppIconSizes.md),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  value,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                    height: AppLineHeights.normal,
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

String _languageLabel(String? localeCode, AppLocalizations l10n) {
  return switch (localeCode) {
    'bn' => l10n.onboardingBangla,
    'en' => l10n.onboardingEnglish,
    _ => l10n.onboardingSummarySystemDefault,
  };
}

String _themeLabel(AppThemePreset theme, AppLocalizations l10n) {
  return switch (theme) {
    AppThemePreset.minimalWhite => l10n.themeMinimalWhite,
    AppThemePreset.softGreen => l10n.themeSoftGreen,
    AppThemePreset.ivoryGold => l10n.themeIvoryGold,
    AppThemePreset.blackGold => l10n.themeBlackGold,
    AppThemePreset.ramadanEmber => l10n.themeRamadanEmber,
    AppThemePreset.mosqueAqua => l10n.themeMosqueAqua,
    AppThemePreset.emeraldEmber => l10n.themeEmeraldEmber,
    AppThemePreset.deepTealNight => l10n.themeDeepTealNight,
    AppThemePreset.manuscriptSepia => l10n.themeManuscriptSepia,
    AppThemePreset.lanternGold => l10n.themeLanternGold,
    AppThemePreset.iamLight => l10n.themeIamLight,
    AppThemePreset.iamDark => l10n.themeIamDark,
  };
}
