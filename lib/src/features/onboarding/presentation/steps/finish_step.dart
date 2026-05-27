import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_preset.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/prayer_settings_localizer.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../models/onboarding_mode.dart';
import '../providers/onboarding_form_state.dart';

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
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          l10n.onboardingFinishStartSmallMessage,
          style: textTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w800,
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
          icon: Icons.checklist_rounded,
          title: l10n.onboardingSummarySetupMode,
          value: formState.mode == OnboardingMode.manual
              ? l10n.onboardingSummaryManual
              : formState.starterPreset.label(l10n),
          accent: tokens.amalAccent,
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
      ],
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
                    fontWeight: FontWeight.w900,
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
