import '../localization/generated/app_localizations.dart';
import 'app_theme_preset.dart';

const appThemePresetOptions = AppThemePreset.values;

extension AppThemePresetLabel on AppThemePreset {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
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
}
