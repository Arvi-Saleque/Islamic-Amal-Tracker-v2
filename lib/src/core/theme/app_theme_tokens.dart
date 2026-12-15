import 'package:flutter/material.dart';

class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppRadius {
  const AppRadius._();

  static const double sm = 6;
  static const double md = 8;
  static const double lg = 12;
  static const double card = 16;
  static const double xl = 20;
  static const double panel = 20;
  static const double pill = 40;
  static const double badge = 99;
  static const double bottomNav = 24;
}

class AppIconSizes {
  const AppIconSizes._();

  static const double xs = 14;
  static const double sm = 16;
  static const double chip = 17;
  static const double option = 18;
  static const double md = 20;
  static const double header = 22;
  static const double lg = 24;
  static const double xl = 40;
  static const double action = 38;
  static const double badge = 44;
  static const double standard = 48;
  static const double summary = 52;
  static const double listLabel = 72;
  static const double hero = 112;
  static const double display = 140;
  static const double swatchHeight = 32;
}

class AppLineHeights {
  const AppLineHeights._();

  static const double compact = 1.25;
  static const double normal = 1.35;
  static const double comfortable = 1.45;
  static const double relaxed = 1.7;
  static const double arabic = 1.8;
}

class AppTypography {
  const AppTypography._();

  static const String primaryFontFamily = 'HindSiliguri';
  static const List<String> fontFamilyFallback = ['MehdiEkushey'];
  static const List<FontFeature> digitalTimeFontFeatures = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle digitalTimeDisplay(AppThemeTokens tokens) {
    return TextStyle(
      color: tokens.textPrimary,
      fontSize: 44,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
      fontFamily: primaryFontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontFeatures: digitalTimeFontFeatures,
    );
  }
}

class AppSheetSizes {
  const AppSheetSizes._();

  static const double min = 0.35;
  static const double initial = 0.55;
  static const double max = 0.85;
}

class AppGridRatios {
  const AppGridRatios._();

  static const double moreSheetTile = 1.25;
}

@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.pagePadding,
    required this.cardPadding,
    required this.sectionGap,
    required this.itemGap,
    required this.cardRadius,
    required this.panelRadius,
    required this.pillRadius,
    required this.iconBadgeSize,
    required this.iconBadgeRadius,
    required this.bottomNavRadius,
    required this.pageBackground,
    required this.cardBackground,
    required this.cardBackgroundSoft,
    required this.elevatedCardBackground,
    required this.headerBackground,
    required this.bottomSheetBackground,
    required this.borderColor,
    required this.borderStrongColor,
    required this.dividerColor,
    required this.cardShadow,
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
    required this.selectedNavColor,
    required this.unselectedNavColor,
    required this.successColor,
    required this.warningColor,
    required this.dangerColor,
    required this.infoColor,
    required this.prayerAccent,
    required this.amalAccent,
    required this.dhikrAccent,
    required this.duaAccent,
    required this.readingAccent,
    required this.reflectionAccent,
    required this.reportsAccent,
    required this.settingsAccent,
    required this.shadowColor,
    // Home screen specific tokens
    required this.homeHeaderBackground,
    required this.homePrayerCardBackground,
    required this.homePrayerCardText,
    required this.homePrayerCardMuted,
    required this.homeProgressAccent,
    required this.homeProgressAccentTrack,
    required this.homeContinueCardBackground,
    required this.homeChipBackground,
    // Alarm screen tokens
    required this.alarmOverlayBackground,
    required this.alarmOverlayText,
    required this.alarmCriticalAction,
    required this.alarmSecondarySurface,
  });

  final double pagePadding;
  final double cardPadding;
  final double sectionGap;
  final double itemGap;
  final double cardRadius;
  final double panelRadius;
  final double pillRadius;
  final double iconBadgeSize;
  final double iconBadgeRadius;
  final double bottomNavRadius;

  final Color pageBackground;
  final Color cardBackground;
  final Color cardBackgroundSoft;
  final Color elevatedCardBackground;
  final Color headerBackground;
  final Color bottomSheetBackground;
  final Color borderColor;
  final Color borderStrongColor;
  final Color dividerColor;
  final Color cardShadow;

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
  final Color selectedNavColor;
  final Color unselectedNavColor;

  final Color successColor;
  final Color warningColor;
  final Color dangerColor;
  final Color infoColor;

  final Color prayerAccent;
  final Color amalAccent;
  final Color dhikrAccent;
  final Color duaAccent;
  final Color readingAccent;
  final Color reflectionAccent;
  final Color reportsAccent;
  final Color settingsAccent;
  final Color shadowColor;

  // Home screen specific tokens
  final Color homeHeaderBackground;
  final Color homePrayerCardBackground;
  final Color homePrayerCardText;
  final Color homePrayerCardMuted;
  final Color homeProgressAccent;
  final Color homeProgressAccentTrack;
  final Color homeContinueCardBackground;
  final Color homeChipBackground;

  // Alarm screen tokens
  final Color alarmOverlayBackground;
  final Color alarmOverlayText;
  final Color alarmCriticalAction;
  final Color alarmSecondarySurface;

  Color get surfaceMuted => cardBackgroundSoft;
  Color get outlineSubtle => borderColor;
  Color get success => successColor;
  Color get warning => warningColor;
  Color get prayer => prayerAccent;
  Color get amal => amalAccent;
  Color get dhikr => dhikrAccent;
  Color get dua => duaAccent;
  Color get selectedNavForeground => selectedNavColor;
  Color get unselectedNavForeground => unselectedNavColor;

  Color trackerAccentForToken(String? token) {
    if (token == null) return settingsAccent;
    switch (token.toLowerCase().trim()) {
      case 'prayer':
        return prayerAccent;
      case 'amal':
        return amalAccent;
      case 'dhikr':
        return dhikrAccent;
      case 'dua':
        return duaAccent;
      case 'reading':
        return readingAccent;
      case 'reflection':
      case 'gunah':
      case 'warning':
        return reflectionAccent;
      case 'reports':
        return reportsAccent;
      case 'reminder':
        return settingsAccent;
      case 'routine':
        return settingsAccent;
      case 'settings':
        return settingsAccent;
      default:
        return settingsAccent;
    }
  }

  @override
  AppThemeTokens copyWith({
    double? pagePadding,
    double? cardPadding,
    double? sectionGap,
    double? itemGap,
    double? cardRadius,
    double? panelRadius,
    double? pillRadius,
    double? iconBadgeSize,
    double? iconBadgeRadius,
    double? bottomNavRadius,
    Color? pageBackground,
    Color? cardBackground,
    Color? cardBackgroundSoft,
    Color? elevatedCardBackground,
    Color? headerBackground,
    Color? bottomSheetBackground,
    Color? borderColor,
    Color? borderStrongColor,
    Color? dividerColor,
    Color? cardShadow,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textInverse,
    Color? primaryAccent,
    Color? secondaryAccent,
    Color? mutedAccent,
    Color? progressFill,
    Color? progressTrack,
    Color? selectedNavBackground,
    Color? selectedNavColor,
    Color? unselectedNavColor,
    Color? successColor,
    Color? warningColor,
    Color? dangerColor,
    Color? infoColor,
    Color? prayerAccent,
    Color? amalAccent,
    Color? dhikrAccent,
    Color? duaAccent,
    Color? readingAccent,
    Color? reflectionAccent,
    Color? reportsAccent,
    Color? settingsAccent,
    Color? shadowColor,
    Color? homeHeaderBackground,
    Color? homePrayerCardBackground,
    Color? homePrayerCardText,
    Color? homePrayerCardMuted,
    Color? homeProgressAccent,
    Color? homeProgressAccentTrack,
    Color? homeContinueCardBackground,
    Color? homeChipBackground,
    Color? alarmOverlayBackground,
    Color? alarmOverlayText,
    Color? alarmCriticalAction,
    Color? alarmSecondarySurface,
  }) {
    return AppThemeTokens(
      pagePadding: pagePadding ?? this.pagePadding,
      cardPadding: cardPadding ?? this.cardPadding,
      sectionGap: sectionGap ?? this.sectionGap,
      itemGap: itemGap ?? this.itemGap,
      cardRadius: cardRadius ?? this.cardRadius,
      panelRadius: panelRadius ?? this.panelRadius,
      pillRadius: pillRadius ?? this.pillRadius,
      iconBadgeSize: iconBadgeSize ?? this.iconBadgeSize,
      iconBadgeRadius: iconBadgeRadius ?? this.iconBadgeRadius,
      bottomNavRadius: bottomNavRadius ?? this.bottomNavRadius,
      pageBackground: pageBackground ?? this.pageBackground,
      cardBackground: cardBackground ?? this.cardBackground,
      cardBackgroundSoft: cardBackgroundSoft ?? this.cardBackgroundSoft,
      elevatedCardBackground:
          elevatedCardBackground ?? this.elevatedCardBackground,
      headerBackground: headerBackground ?? this.headerBackground,
      bottomSheetBackground:
          bottomSheetBackground ?? this.bottomSheetBackground,
      borderColor: borderColor ?? this.borderColor,
      borderStrongColor: borderStrongColor ?? this.borderStrongColor,
      dividerColor: dividerColor ?? this.dividerColor,
      cardShadow: cardShadow ?? this.cardShadow,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      textInverse: textInverse ?? this.textInverse,
      primaryAccent: primaryAccent ?? this.primaryAccent,
      secondaryAccent: secondaryAccent ?? this.secondaryAccent,
      mutedAccent: mutedAccent ?? this.mutedAccent,
      progressFill: progressFill ?? this.progressFill,
      progressTrack: progressTrack ?? this.progressTrack,
      selectedNavBackground:
          selectedNavBackground ?? this.selectedNavBackground,
      selectedNavColor: selectedNavColor ?? this.selectedNavColor,
      unselectedNavColor: unselectedNavColor ?? this.unselectedNavColor,
      successColor: successColor ?? this.successColor,
      warningColor: warningColor ?? this.warningColor,
      dangerColor: dangerColor ?? this.dangerColor,
      infoColor: infoColor ?? this.infoColor,
      prayerAccent: prayerAccent ?? this.prayerAccent,
      amalAccent: amalAccent ?? this.amalAccent,
      dhikrAccent: dhikrAccent ?? this.dhikrAccent,
      duaAccent: duaAccent ?? this.duaAccent,
      readingAccent: readingAccent ?? this.readingAccent,
      reflectionAccent: reflectionAccent ?? this.reflectionAccent,
      reportsAccent: reportsAccent ?? this.reportsAccent,
      settingsAccent: settingsAccent ?? this.settingsAccent,
      shadowColor: shadowColor ?? this.shadowColor,
      homeHeaderBackground: homeHeaderBackground ?? this.homeHeaderBackground,
      homePrayerCardBackground:
          homePrayerCardBackground ?? this.homePrayerCardBackground,
      homePrayerCardText: homePrayerCardText ?? this.homePrayerCardText,
      homePrayerCardMuted: homePrayerCardMuted ?? this.homePrayerCardMuted,
      homeProgressAccent: homeProgressAccent ?? this.homeProgressAccent,
      homeProgressAccentTrack:
          homeProgressAccentTrack ?? this.homeProgressAccentTrack,
      homeContinueCardBackground:
          homeContinueCardBackground ?? this.homeContinueCardBackground,
      homeChipBackground: homeChipBackground ?? this.homeChipBackground,
      alarmOverlayBackground:
          alarmOverlayBackground ?? this.alarmOverlayBackground,
      alarmOverlayText: alarmOverlayText ?? this.alarmOverlayText,
      alarmCriticalAction: alarmCriticalAction ?? this.alarmCriticalAction,
      alarmSecondarySurface:
          alarmSecondarySurface ?? this.alarmSecondarySurface,
    );
  }

  @override
  AppThemeTokens lerp(ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;

    double lerpDouble(double a, double b) => a + (b - a) * t;
    Color lerpColor(Color a, Color b) => Color.lerp(a, b, t)!;

    return AppThemeTokens(
      pagePadding: lerpDouble(pagePadding, other.pagePadding),
      cardPadding: lerpDouble(cardPadding, other.cardPadding),
      sectionGap: lerpDouble(sectionGap, other.sectionGap),
      itemGap: lerpDouble(itemGap, other.itemGap),
      cardRadius: lerpDouble(cardRadius, other.cardRadius),
      panelRadius: lerpDouble(panelRadius, other.panelRadius),
      pillRadius: lerpDouble(pillRadius, other.pillRadius),
      iconBadgeSize: lerpDouble(iconBadgeSize, other.iconBadgeSize),
      iconBadgeRadius: lerpDouble(iconBadgeRadius, other.iconBadgeRadius),
      bottomNavRadius: lerpDouble(bottomNavRadius, other.bottomNavRadius),
      pageBackground: lerpColor(pageBackground, other.pageBackground),
      cardBackground: lerpColor(cardBackground, other.cardBackground),
      cardBackgroundSoft: lerpColor(
        cardBackgroundSoft,
        other.cardBackgroundSoft,
      ),
      elevatedCardBackground: lerpColor(
        elevatedCardBackground,
        other.elevatedCardBackground,
      ),
      headerBackground: lerpColor(headerBackground, other.headerBackground),
      bottomSheetBackground: lerpColor(
        bottomSheetBackground,
        other.bottomSheetBackground,
      ),
      borderColor: lerpColor(borderColor, other.borderColor),
      borderStrongColor: lerpColor(borderStrongColor, other.borderStrongColor),
      dividerColor: lerpColor(dividerColor, other.dividerColor),
      cardShadow: lerpColor(cardShadow, other.cardShadow),
      textPrimary: lerpColor(textPrimary, other.textPrimary),
      textSecondary: lerpColor(textSecondary, other.textSecondary),
      textMuted: lerpColor(textMuted, other.textMuted),
      textInverse: lerpColor(textInverse, other.textInverse),
      primaryAccent: lerpColor(primaryAccent, other.primaryAccent),
      secondaryAccent: lerpColor(secondaryAccent, other.secondaryAccent),
      mutedAccent: lerpColor(mutedAccent, other.mutedAccent),
      progressFill: lerpColor(progressFill, other.progressFill),
      progressTrack: lerpColor(progressTrack, other.progressTrack),
      selectedNavBackground: lerpColor(
        selectedNavBackground,
        other.selectedNavBackground,
      ),
      selectedNavColor: lerpColor(selectedNavColor, other.selectedNavColor),
      unselectedNavColor: lerpColor(
        unselectedNavColor,
        other.unselectedNavColor,
      ),
      successColor: lerpColor(successColor, other.successColor),
      warningColor: lerpColor(warningColor, other.warningColor),
      dangerColor: lerpColor(dangerColor, other.dangerColor),
      infoColor: lerpColor(infoColor, other.infoColor),
      prayerAccent: lerpColor(prayerAccent, other.prayerAccent),
      amalAccent: lerpColor(amalAccent, other.amalAccent),
      dhikrAccent: lerpColor(dhikrAccent, other.dhikrAccent),
      duaAccent: lerpColor(duaAccent, other.duaAccent),
      readingAccent: lerpColor(readingAccent, other.readingAccent),
      reflectionAccent: lerpColor(reflectionAccent, other.reflectionAccent),
      reportsAccent: lerpColor(reportsAccent, other.reportsAccent),
      settingsAccent: lerpColor(settingsAccent, other.settingsAccent),
      shadowColor: lerpColor(shadowColor, other.shadowColor),
      homeHeaderBackground: lerpColor(
        homeHeaderBackground,
        other.homeHeaderBackground,
      ),
      homePrayerCardBackground: lerpColor(
        homePrayerCardBackground,
        other.homePrayerCardBackground,
      ),
      homePrayerCardText: lerpColor(
        homePrayerCardText,
        other.homePrayerCardText,
      ),
      homePrayerCardMuted: lerpColor(
        homePrayerCardMuted,
        other.homePrayerCardMuted,
      ),
      homeProgressAccent: lerpColor(
        homeProgressAccent,
        other.homeProgressAccent,
      ),
      homeProgressAccentTrack: lerpColor(
        homeProgressAccentTrack,
        other.homeProgressAccentTrack,
      ),
      homeContinueCardBackground: lerpColor(
        homeContinueCardBackground,
        other.homeContinueCardBackground,
      ),
      homeChipBackground: lerpColor(
        homeChipBackground,
        other.homeChipBackground,
      ),
      alarmOverlayBackground: lerpColor(
        alarmOverlayBackground,
        other.alarmOverlayBackground,
      ),
      alarmOverlayText: lerpColor(alarmOverlayText, other.alarmOverlayText),
      alarmCriticalAction: lerpColor(
        alarmCriticalAction,
        other.alarmCriticalAction,
      ),
      alarmSecondarySurface: lerpColor(
        alarmSecondarySurface,
        other.alarmSecondarySurface,
      ),
    );
  }
}

extension AppThemeContext on BuildContext {
  AppThemeTokens get tokens => Theme.of(this).extension<AppThemeTokens>()!;

  /// [shadows] in a light theme, none in a dark one: a shadow on a dark
  /// page reads as a smudge or a glow, so dark cards rely on their lighter
  /// surface instead (UX audit, 2026-12-14).
  List<BoxShadow>? lightShadows(List<BoxShadow> shadows) =>
      Theme.of(this).brightness == Brightness.dark ? null : shadows;
}
