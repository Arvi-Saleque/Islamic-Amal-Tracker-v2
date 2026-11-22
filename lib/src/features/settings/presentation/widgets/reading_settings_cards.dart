import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/text_reading_settings_repository.dart';
import 'arabic_font_settings_card.dart';
import 'settings_list.dart';

// "লেখা ও পড়া" (Settings): app text size, Bangla reading text and the
// easy reading mode. The Arabic card is in arabic_font_settings_card.dart.

String appTextScaleLabel(AppLocalizations l10n, AppTextScale scale) =>
    switch (scale) {
      AppTextScale.small => l10n.textSizeSmall,
      AppTextScale.normal => l10n.textSizeNormal,
      AppTextScale.large => l10n.textSizeLarge,
      AppTextScale.extraLarge => l10n.textSizeExtraLarge,
    };

/// The app's text size on top of the phone's (see [AppTextSettings]).
class AppTextSizeCard extends ConsumerWidget {
  const AppTextSizeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text =
        ref.watch(appTextSettingsProvider).value ?? const AppTextSettings();
    final repo = ref.read(arabicFontSettingsRepositoryProvider);
    return SettingsGroup(
      padded: true,
      children: [
        ReadingCardTitle(l10n.readingAppTextSizeTitle),
        SegmentedButton<AppTextScale>(
          segments: [
            for (final option in AppTextScale.values)
              ButtonSegment(
                value: option,
                label: Text(appTextScaleLabel(l10n, option)),
              ),
          ],
          selected: {text.scale},
          showSelectedIcon: false,
          onSelectionChanged: text.followPhone
              ? null
              : (selected) => repo.saveAppTextSettings(
                  AppTextSettings(followPhone: false, scale: selected.first),
                ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SettingsSwitchLine(
          label: l10n.textSizeFollowPhone,
          value: text.followPhone,
          onChanged: (value) => repo.saveAppTextSettings(
            AppTextSettings(followPhone: value, scale: text.scale),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ReadingPreviewBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.readingPreviewSample,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: tokens.textPrimary),
              ),
              Text(
                l10n.readingPreviewNote,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Size of a dua's Bangla meaning and pronunciation, and whether the
/// pronunciation shows.
class BanglaReadingCard extends ConsumerWidget {
  const BanglaReadingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    return SettingsGroup(
      padded: true,
      children: [
        ReadingCardTitle(l10n.banglaReadingTitle),
        ReadingSizeStepper(
          label: l10n.banglaSizeTitle,
          // The size on screen: in easy mode that is at least its own size.
          value: settings.effective.banglaSize,
          min: settings.banglaSizeFloor,
          max: ArabicFontSettings.maxBanglaSize,
          step: 1,
          decreaseTooltip: l10n.textSizeSmall,
          increaseTooltip: l10n.textSizeLarge,
          onChanged: (value) =>
              saveReadingSettings(ref, settings.copyWith(banglaSize: value)),
        ),
        SettingsSwitchLine(
          label: l10n.showTransliterationTitle,
          value: settings.showTransliteration,
          onChanged: (value) => saveReadingSettings(
            ref,
            settings.copyWith(showTransliteration: value),
          ),
        ),
      ],
    );
  }
}

/// [base] at the reading size of [settings] (easy mode included): bigger,
/// darker and upright in easy mode.
TextStyle? readingBanglaStyle(
  TextStyle? base,
  ArabicFontSettings settings, {
  Color? color,
  bool italic = false,
}) {
  final shown = settings.effective;
  return base?.copyWith(
    fontSize: shown.banglaSize,
    height: 1.6,
    color: color,
    fontWeight: shown.easyMode ? FontWeight.w600 : null,
    fontStyle: italic && !shown.easyMode ? FontStyle.italic : FontStyle.normal,
  );
}

/// "সহজে পড়ার মোড": one switch for big, bold, widely spaced reading text.
class EasyReadingCard extends ConsumerWidget {
  const EasyReadingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final settings =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    return SettingsGroup(
      color: Color.alphaBlend(
        tokens.primaryAccent.withValues(alpha: 0.14),
        tokens.cardBackground,
      ),
      children: [
        SettingsSwitchRow(
          icon: Icons.visibility_rounded,
          title: l10n.easyReadingTitle,
          subtitle: l10n.easyReadingHint,
          value: settings.easyMode,
          onChanged: (value) =>
              saveReadingSettings(ref, settings.copyWith(easyMode: value)),
        ),
      ],
    );
  }
}
