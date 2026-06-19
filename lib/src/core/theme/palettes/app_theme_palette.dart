part of '../app_theme.dart';

class _ThemePalette {
  const _ThemePalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceSoft,
    required this.elevatedSurface,
    required this.headerSurface,
    required this.border,
    required this.borderStrong,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textInverse,
    required this.primaryAccent,
    required this.secondaryAccent,
    required this.mutedAccent,
    required this.progressFill,
    required this.progressTrack,
    required this.selectedNavBackground,
    required this.shadowColor,
    required this.alarmOverlayBackground,
    required this.alarmOverlayText,
    required this.alarmCriticalAction,
    required this.alarmSecondarySurface,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceSoft;
  final Color elevatedSurface;
  final Color headerSurface;
  final Color border;
  final Color borderStrong;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textInverse;
  final Color primaryAccent;
  final Color secondaryAccent;
  final Color mutedAccent;
  final Color progressFill;
  final Color progressTrack;
  final Color selectedNavBackground;
  final Color shadowColor;
  final Color alarmOverlayBackground;
  final Color alarmOverlayText;
  final Color alarmCriticalAction;
  final Color alarmSecondarySurface;

  AppThemeTokens get tokens => AppThemeTokens(
    pagePadding: AppSpacing.lg,
    cardPadding: AppSpacing.lg,
    sectionGap: AppSpacing.xl,
    itemGap: AppSpacing.md,
    cardRadius: AppRadius.card,
    panelRadius: AppRadius.panel,
    pillRadius: AppRadius.pill,
    iconBadgeSize: AppIconSizes.standard,
    iconBadgeRadius: AppRadius.badge,
    bottomNavRadius: AppRadius.bottomNav,
    pageBackground: background,
    cardBackground: surface,
    cardBackgroundSoft: surfaceSoft,
    elevatedCardBackground: elevatedSurface,
    headerBackground: headerSurface,
    bottomSheetBackground: elevatedSurface,
    borderColor: border,
    borderStrongColor: borderStrong,
    dividerColor: divider,
    cardShadow: shadowColor,
    textPrimary: textPrimary,
    textSecondary: textSecondary,
    textMuted: textMuted,
    textInverse: textInverse,
    primaryAccent: primaryAccent,
    secondaryAccent: secondaryAccent,
    mutedAccent: mutedAccent,
    progressFill: progressFill,
    progressTrack: progressTrack,
    selectedNavBackground: selectedNavBackground,
    selectedNavColor: primaryAccent,
    unselectedNavColor: textSecondary,
    // State colors — dynamic semantic colors
    successColor: brightness == Brightness.dark
        ? const Color(0xFF34D399)
        : const Color(0xFF10B981),
    warningColor: brightness == Brightness.dark
        ? const Color(0xFFFBBF24)
        : const Color(0xFFF59E0B),
    dangerColor: brightness == Brightness.dark
        ? const Color(0xFFF87171)
        : const Color(0xFFEF4444),
    infoColor: brightness == Brightness.dark
        ? const Color(0xFF60A5FA)
        : const Color(0xFF3B82F6),
    // Section accents — derived from the theme's own palette
    prayerAccent: primaryAccent,
    amalAccent: primaryAccent,
    dhikrAccent: secondaryAccent,
    duaAccent: primaryAccent,
    readingAccent: secondaryAccent,
    reflectionAccent: primaryAccent,
    reportsAccent: primaryAccent,
    settingsAccent: textMuted,
    shadowColor: shadowColor,
    // Home screen tokens — sensible defaults for all themes
    homeHeaderBackground: surfaceSoft,
    homePrayerCardBackground: primaryAccent,
    homePrayerCardText: Colors.white,
    homePrayerCardMuted: Colors.white.withValues(alpha: 0.7),
    homeProgressAccent: secondaryAccent,
    homeProgressAccentTrack: surfaceSoft,
    homeContinueCardBackground: surfaceSoft,
    homeChipBackground: surfaceSoft,
    alarmOverlayBackground: alarmOverlayBackground,
    alarmOverlayText: alarmOverlayText,
    alarmCriticalAction: alarmCriticalAction,
    alarmSecondarySurface: alarmSecondarySurface,
  );
}

_ThemePalette _paletteFor(AppThemePreset preset) {
  return switch (preset) {
    AppThemePreset.iamLight => _kIamLightPalette,
    AppThemePreset.iamDark => _kIamDarkPalette,
    AppThemePreset.minimalWhite => _kMinimalWhitePalette,
    AppThemePreset.softGreen => _kSoftGreenPalette,
    AppThemePreset.ivoryGold => _kIvoryGoldPalette,
    AppThemePreset.blackGold => _kBlackGoldPalette,
    AppThemePreset.ramadanEmber => _kRamadanEmberPalette,
    AppThemePreset.mosqueAqua => _kMosqueAquaPalette,
    AppThemePreset.emeraldEmber => _kEmeraldEmberPalette,
    AppThemePreset.deepTealNight => _kDeepTealNightPalette,
    AppThemePreset.manuscriptSepia => _kManuscriptSepiaPalette,
    AppThemePreset.lanternGold => _kLanternGoldPalette,
  };
}
