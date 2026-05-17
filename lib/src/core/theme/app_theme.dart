import 'package:flutter/material.dart';

import 'app_theme_preset.dart';
import 'app_theme_tokens.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData fromPreset(AppThemePreset preset) {
    final palette = _paletteFor(preset);
    final tokens = palette.tokens;
    final colorScheme = _colorSchemeFor(palette);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.pageBackground,
      fontFamily: 'Roboto',
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: tokens.pageBackground,
        foregroundColor: tokens.textPrimary,
        titleTextStyle: TextStyle(
          color: tokens.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
      ),
      textTheme: _buildTextTheme(tokens),
      cardTheme: CardThemeData(
        color: tokens.cardBackground,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.borderColor),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.dividerColor,
        space: 1,
        thickness: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.cardBackground,
        indicatorColor: tokens.selectedNavBackground,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? tokens.selectedNavColor
                : tokens.unselectedNavColor,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            color: selected
                ? tokens.selectedNavColor
                : tokens.unselectedNavColor,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            letterSpacing: 0,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.primaryAccent,
          foregroundColor: tokens.textInverse,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.pillRadius),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.primaryAccent,
          side: BorderSide(color: tokens.borderStrongColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.pillRadius),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.primaryAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.pillRadius),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.cardBackgroundSoft,
        selectedColor: tokens.selectedNavBackground,
        side: BorderSide(color: tokens.borderColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.pillRadius),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 2,
        ),
        labelStyle: TextStyle(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
          letterSpacing: 0,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.elevatedCardBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.panelRadius),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.elevatedCardBackground,
        elevation: 0,
        modalElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(tokens.panelRadius),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.textPrimary,
        contentTextStyle: TextStyle(color: tokens.textInverse),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.cardBackground,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.primaryAccent, width: 1.4),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: tokens.textSecondary,
        textColor: tokens.textPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      iconTheme: IconThemeData(color: tokens.textSecondary, size: 22),
      extensions: [tokens],
    );
  }

  static AppThemeTokens tokensForPreset(AppThemePreset preset) {
    return _paletteFor(preset).tokens;
  }

  static ColorScheme _colorSchemeFor(_ThemePalette palette) {
    if (palette.brightness == Brightness.dark) {
      return ColorScheme.dark(
        primary: palette.primaryAccent,
        onPrimary: palette.textInverse,
        primaryContainer: palette.selectedNavBackground,
        onPrimaryContainer: palette.textPrimary,
        secondary: palette.secondaryAccent,
        onSecondary: palette.textInverse,
        secondaryContainer: palette.mutedAccent,
        onSecondaryContainer: palette.textPrimary,
        tertiary: palette.primaryAccent,
        onTertiary: palette.textInverse,
        tertiaryContainer: palette.surfaceSoft,
        onTertiaryContainer: palette.textPrimary,
        surface: palette.surface,
        onSurface: palette.textPrimary,
        surfaceDim: palette.background,
        surfaceBright: palette.elevatedSurface,
        onSurfaceVariant: palette.textSecondary,
        // ignore: deprecated_member_use
        surfaceVariant: palette.surfaceSoft,
        surfaceContainerLowest: palette.background,
        surfaceContainerLow: palette.surface,
        surfaceContainer: palette.surface,
        surfaceContainerHigh: palette.surfaceSoft,
        surfaceContainerHighest: palette.elevatedSurface,
        error: palette.secondaryAccent,
        onError: palette.textInverse,
        outline: palette.border,
        outlineVariant: palette.divider,
        shadow: palette.shadowColor,
        scrim: palette.shadowColor,
        inverseSurface: palette.textPrimary,
        onInverseSurface: palette.textInverse,
        inversePrimary: palette.secondaryAccent,
        surfaceTint: palette.primaryAccent,
      ).copyWith(
        errorContainer: palette.mutedAccent,
        onErrorContainer: palette.textPrimary,
      );
    }

    return ColorScheme.light(
      primary: palette.primaryAccent,
      onPrimary: palette.textInverse,
      primaryContainer: palette.selectedNavBackground,
      onPrimaryContainer: palette.textPrimary,
      secondary: palette.secondaryAccent,
      onSecondary: palette.textInverse,
      secondaryContainer: palette.mutedAccent,
      onSecondaryContainer: palette.textPrimary,
      tertiary: palette.primaryAccent,
      onTertiary: palette.textInverse,
      tertiaryContainer: palette.surfaceSoft,
      onTertiaryContainer: palette.textPrimary,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      surfaceDim: palette.background,
      surfaceBright: palette.elevatedSurface,
      onSurfaceVariant: palette.textSecondary,
      // ignore: deprecated_member_use
      surfaceVariant: palette.surfaceSoft,
      surfaceContainerLowest: palette.background,
      surfaceContainerLow: palette.surface,
      surfaceContainer: palette.surface,
      surfaceContainerHigh: palette.surfaceSoft,
      surfaceContainerHighest: palette.elevatedSurface,
      error: palette.secondaryAccent,
      onError: palette.textInverse,
      outline: palette.border,
      outlineVariant: palette.divider,
      shadow: palette.shadowColor,
      scrim: palette.shadowColor,
      inverseSurface: palette.textPrimary,
      onInverseSurface: palette.textInverse,
      inversePrimary: palette.secondaryAccent,
      surfaceTint: palette.primaryAccent,
    ).copyWith(
      errorContainer: palette.mutedAccent,
      onErrorContainer: palette.textPrimary,
    );
  }

  static TextTheme _buildTextTheme(AppThemeTokens tokens) {
    return TextTheme(
      displayLarge: TextStyle(
        color: tokens.textPrimary,
        fontSize: 52,
        fontWeight: FontWeight.w900,
        letterSpacing: 0,
      ),
      displayMedium: TextStyle(
        color: tokens.textPrimary,
        fontSize: 42,
        fontWeight: FontWeight.w900,
        letterSpacing: 0,
      ),
      displaySmall: TextStyle(
        color: tokens.textPrimary,
        fontSize: 32,
        fontWeight: FontWeight.w900,
        letterSpacing: 0,
      ),
      headlineLarge: TextStyle(
        color: tokens.textPrimary,
        fontSize: 26,
        fontWeight: FontWeight.w900,
        letterSpacing: 0,
      ),
      headlineMedium: TextStyle(
        color: tokens.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: 0,
      ),
      headlineSmall: TextStyle(
        color: tokens.textPrimary,
        fontSize: 19,
        fontWeight: FontWeight.w800,
        letterSpacing: 0,
      ),
      titleLarge: TextStyle(
        color: tokens.textPrimary,
        fontSize: 17,
        fontWeight: FontWeight.w800,
        letterSpacing: 0,
      ),
      titleMedium: TextStyle(
        color: tokens.textPrimary,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      titleSmall: TextStyle(
        color: tokens.textPrimary,
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      bodyLarge: TextStyle(
        color: tokens.textPrimary,
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        height: AppLineHeights.comfortable,
        letterSpacing: 0,
      ),
      bodyMedium: TextStyle(
        color: tokens.textPrimary,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        height: AppLineHeights.comfortable,
        letterSpacing: 0,
      ),
      bodySmall: TextStyle(
        color: tokens.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.4,
        letterSpacing: 0,
      ),
      labelLarge: TextStyle(
        color: tokens.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      labelMedium: TextStyle(
        color: tokens.textSecondary,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      labelSmall: TextStyle(
        color: tokens.textMuted,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
    );
  }

  static _ThemePalette _paletteFor(AppThemePreset preset) {
    return switch (preset) {
      AppThemePreset.minimalWhite => const _ThemePalette(
        brightness: Brightness.light,
        background: Color(0xFFFAFAF7),
        surface: Color(0xFFFFFFFF),
        surfaceSoft: Color(0xFFF2F4EF),
        elevatedSurface: Color(0xFFFFFFFF),
        headerSurface: Color(0xFFFFFFFF),
        border: Color(0xFFE1E6DC),
        borderStrong: Color(0xFFC9D2C4),
        divider: Color(0xFFE8ECE4),
        textPrimary: Color(0xFF17231D),
        textSecondary: Color(0xFF5C675F),
        textMuted: Color(0xFF8A948C),
        textInverse: Color(0xFFFFFFFF),
        primaryAccent: Color(0xFF1F7A5A),
        secondaryAccent: Color(0xFFC09A3B),
        mutedAccent: Color(0xFF7E927F),
        progressFill: Color(0xFF1F7A5A),
        progressTrack: Color(0xFFE5EBDD),
        selectedNavBackground: Color(0xFFE6F1EA),
        shadowColor: Color(0xFF17231D),
      ),
      AppThemePreset.softGreen => const _ThemePalette(
        brightness: Brightness.light,
        background: Color(0xFFF2F7EF),
        surface: Color(0xFFFFFFFF),
        surfaceSoft: Color(0xFFE8F0E3),
        elevatedSurface: Color(0xFFFFFFFF),
        headerSurface: Color(0xFFFFFFFF),
        border: Color(0xFFD5E2CD),
        borderStrong: Color(0xFFB8C9AF),
        divider: Color(0xFFE1EBDD),
        textPrimary: Color(0xFF14241C),
        textSecondary: Color(0xFF586A5E),
        textMuted: Color(0xFF879485),
        textInverse: Color(0xFFFFFFFF),
        primaryAccent: Color(0xFF246B4D),
        secondaryAccent: Color(0xFFB79A42),
        mutedAccent: Color(0xFF7D976D),
        progressFill: Color(0xFF246B4D),
        progressTrack: Color(0xFFDCE9D5),
        selectedNavBackground: Color(0xFFE3F0E5),
        shadowColor: Color(0xFF14241C),
      ),
      AppThemePreset.ivoryGold => const _ThemePalette(
        brightness: Brightness.light,
        background: Color(0xFFFBF8EF),
        surface: Color(0xFFFFFCF4),
        surfaceSoft: Color(0xFFF3EBD9),
        elevatedSurface: Color(0xFFFFFCF4),
        headerSurface: Color(0xFFFFFCF4),
        border: Color(0xFFE6D9BD),
        borderStrong: Color(0xFFCDBB95),
        divider: Color(0xFFEFE4CB),
        textPrimary: Color(0xFF2A2318),
        textSecondary: Color(0xFF675C46),
        textMuted: Color(0xFF95886C),
        textInverse: Color(0xFFFFFFFF),
        primaryAccent: Color(0xFF8A671F),
        secondaryAccent: Color(0xFF236B59),
        mutedAccent: Color(0xFF9A875B),
        progressFill: Color(0xFF8A671F),
        progressTrack: Color(0xFFEDE2C8),
        selectedNavBackground: Color(0xFFF0E6CC),
        shadowColor: Color(0xFF2A2318),
      ),
      AppThemePreset.blackGold => const _ThemePalette(
        brightness: Brightness.dark,
        background: Color(0xFF0E120F),
        surface: Color(0xFF181D19),
        surfaceSoft: Color(0xFF222920),
        elevatedSurface: Color(0xFF1E241F),
        headerSurface: Color(0xFF1A201B),
        border: Color(0xFF2F382F),
        borderStrong: Color(0xFF47533F),
        divider: Color(0xFF293229),
        textPrimary: Color(0xFFF3F0E6),
        textSecondary: Color(0xFFC5C0B3),
        textMuted: Color(0xFF918E84),
        textInverse: Color(0xFF10140F),
        primaryAccent: Color(0xFFD5AF54),
        secondaryAccent: Color(0xFFC2AD78),
        mutedAccent: Color(0xFF8A8268),
        progressFill: Color(0xFFD5AF54),
        progressTrack: Color(0xFF303727),
        selectedNavBackground: Color(0xFF332D1E),
        shadowColor: Color(0xFF000000),
      ),
      AppThemePreset.ramadanEmber => const _ThemePalette(
        brightness: Brightness.dark,
        background: Color(0xFF1A101E),
        surface: Color(0xFF281C2B),
        surfaceSoft: Color(0xFF342640),
        elevatedSurface: Color(0xFF2E2134),
        headerSurface: Color(0xFF2B1F32),
        border: Color(0xFF46364F),
        borderStrong: Color(0xFF5C4767),
        divider: Color(0xFF3A2A45),
        textPrimary: Color(0xFFF7EEE4),
        textSecondary: Color(0xFFD1C0CE),
        textMuted: Color(0xFFA08D9E),
        textInverse: Color(0xFF1A101E),
        primaryAccent: Color(0xFFE2B76F),
        secondaryAccent: Color(0xFFC87945),
        mutedAccent: Color(0xFF9C8466),
        progressFill: Color(0xFFE2B76F),
        progressTrack: Color(0xFF48334A),
        selectedNavBackground: Color(0xFF3B3028),
        shadowColor: Color(0xFF000000),
      ),
      AppThemePreset.mosqueAqua => const _ThemePalette(
        brightness: Brightness.light,
        background: Color(0xFFEAF4F1),
        surface: Color(0xFFF9FCFA),
        surfaceSoft: Color(0xFFDDEBE7),
        elevatedSurface: Color(0xFFFFFFFF),
        headerSurface: Color(0xFFF9FCFA),
        border: Color(0xFFBBD2CD),
        borderStrong: Color(0xFF94B9B2),
        divider: Color(0xFFD5E5E1),
        textPrimary: Color(0xFF102528),
        textSecondary: Color(0xFF526B6C),
        textMuted: Color(0xFF839596),
        textInverse: Color(0xFFFFFFFF),
        primaryAccent: Color(0xFF0C6470),
        secondaryAccent: Color(0xFFB79A42),
        mutedAccent: Color(0xFF739492),
        progressFill: Color(0xFF0C6470),
        progressTrack: Color(0xFFD3E5E0),
        selectedNavBackground: Color(0xFFDDF0EC),
        shadowColor: Color(0xFF102528),
      ),
      AppThemePreset.emeraldEmber => const _ThemePalette(
        brightness: Brightness.dark,
        background: Color(0xFF091E17),
        surface: Color(0xFF123225),
        surfaceSoft: Color(0xFF1B4432),
        elevatedSurface: Color(0xFF173B2C),
        headerSurface: Color(0xFF143628),
        border: Color(0xFF285642),
        borderStrong: Color(0xFF3A7058),
        divider: Color(0xFF214A38),
        textPrimary: Color(0xFFEFF5EC),
        textSecondary: Color(0xFFBBD0C2),
        textMuted: Color(0xFF8EA595),
        textInverse: Color(0xFF071A13),
        primaryAccent: Color(0xFFD4AC5B),
        secondaryAccent: Color(0xFF4DA878),
        mutedAccent: Color(0xFF8C9364),
        progressFill: Color(0xFFD4AC5B),
        progressTrack: Color(0xFF284D35),
        selectedNavBackground: Color(0xFF302C1C),
        shadowColor: Color(0xFF000000),
      ),
      AppThemePreset.deepTealNight => const _ThemePalette(
        brightness: Brightness.dark,
        background: Color(0xFF081A22),
        surface: Color(0xFF102B36),
        surfaceSoft: Color(0xFF173745),
        elevatedSurface: Color(0xFF143240),
        headerSurface: Color(0xFF112E3B),
        border: Color(0xFF254A5E),
        borderStrong: Color(0xFF35647A),
        divider: Color(0xFF1F4052),
        textPrimary: Color(0xFFEAF3F1),
        textSecondary: Color(0xFFB8CCCF),
        textMuted: Color(0xFF8BA4AA),
        textInverse: Color(0xFF061820),
        primaryAccent: Color(0xFF66B7C8),
        secondaryAccent: Color(0xFFD6B76B),
        mutedAccent: Color(0xFF7899A2),
        progressFill: Color(0xFF66B7C8),
        progressTrack: Color(0xFF244858),
        selectedNavBackground: Color(0xFF183A44),
        shadowColor: Color(0xFF000000),
      ),
      AppThemePreset.manuscriptSepia => const _ThemePalette(
        brightness: Brightness.light,
        background: Color(0xFFF4EBD3),
        surface: Color(0xFFFCF6E5),
        surfaceSoft: Color(0xFFECE0C2),
        elevatedSurface: Color(0xFFFFF8E8),
        headerSurface: Color(0xFFFCF6E5),
        border: Color(0xFFD7C7A1),
        borderStrong: Color(0xFFBCA97C),
        divider: Color(0xFFE6D7B6),
        textPrimary: Color(0xFF2F271A),
        textSecondary: Color(0xFF695D46),
        textMuted: Color(0xFF94876D),
        textInverse: Color(0xFFFFFFFF),
        primaryAccent: Color(0xFF7A552E),
        secondaryAccent: Color(0xFF6F7E3E),
        mutedAccent: Color(0xFF9A8256),
        progressFill: Color(0xFF7A552E),
        progressTrack: Color(0xFFE6D7B6),
        selectedNavBackground: Color(0xFFEADBC0),
        shadowColor: Color(0xFF2F271A),
      ),
      AppThemePreset.lanternGold => const _ThemePalette(
        brightness: Brightness.dark,
        background: Color(0xFF0B0907),
        surface: Color(0xFF1C1610),
        surfaceSoft: Color(0xFF2A2118),
        elevatedSurface: Color(0xFF241B13),
        headerSurface: Color(0xFF211811),
        border: Color(0xFF3D3024),
        borderStrong: Color(0xFF594633),
        divider: Color(0xFF32271D),
        textPrimary: Color(0xFFF7EFE3),
        textSecondary: Color(0xFFD1BFA8),
        textMuted: Color(0xFF9D8D7C),
        textInverse: Color(0xFF0B0907),
        primaryAccent: Color(0xFFE3B765),
        secondaryAccent: Color(0xFFC48255),
        mutedAccent: Color(0xFF9A7D58),
        progressFill: Color(0xFFE3B765),
        progressTrack: Color(0xFF3C2D1D),
        selectedNavBackground: Color(0xFF3A2B19),
        shadowColor: Color(0xFF000000),
      ),
      AppThemePreset.iamLight => const _ThemePalette(
        brightness: Brightness.light,
        background: Color(0xFFF2F1EC),
        surface: Color(0xFFF7F6F1),
        surfaceSoft: Color(0xFFFBFAF5),
        elevatedSurface: Color(0xFFFCFAF3),
        headerSurface: Color(0xFFF7F6F1),
        border: Color(0xFFE6E3DA),
        borderStrong: Color(0xFFD8D2C2),
        divider: Color(0xFFE6E3DA),
        textPrimary: Color(0xFF1F2937),
        textSecondary: Color(0xFF4B5563),
        textMuted: Color(0xFF6B7280),
        textInverse: Color(0xFFFFFFFF),
        primaryAccent: Color(0xFFE4B007),
        secondaryAccent: Color(0xFFE5C158),
        mutedAccent: Color(0xFFF3EAD1),
        progressFill: Color(0xFFE4B007),
        progressTrack: Color(0xFFE6E3DA),
        selectedNavBackground: Color(0xFFF3EAD1),
        shadowColor: Color(0xFF1F2937),
      ),
      AppThemePreset.iamDark => const _ThemePalette(
        brightness: Brightness.dark,
        background: Color(0xFF0A0A0A),
        surface: Color(0xFF1A1A1A),
        surfaceSoft: Color(0xFF242424),
        elevatedSurface: Color(0xFF2A2A2A),
        headerSurface: Color(0xFF1A1A1A),
        border: Color(0xFF3A3A3A),
        borderStrong: Color(0xFF4A4A4A),
        divider: Color(0xFF3A3A3A),
        textPrimary: Color(0xFFFFFFFF),
        textSecondary: Color(0xFFE0E0E0),
        textMuted: Color(0xFFB0B0B0),
        textInverse: Color(0xFF0A0A0A),
        primaryAccent: Color(0xFFD4AF37),
        secondaryAccent: Color(0xFFE5C158),
        mutedAccent: Color(0xFF3A3320),
        progressFill: Color(0xFFD4AF37),
        progressTrack: Color(0xFF3A3A3A),
        selectedNavBackground: Color(0xFF2A2415),
        shadowColor: Color(0xFF000000),
      ),
    };
  }
}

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
    // State colors — derived from the theme's own palette
    successColor: primaryAccent,
    warningColor: secondaryAccent,
    dangerColor: secondaryAccent,
    infoColor: primaryAccent,
    // Section accents — derived from the theme's own palette
    prayerAccent: primaryAccent,
    amalAccent: primaryAccent,
    dhikrAccent: secondaryAccent,
    duaAccent: primaryAccent,
    readingAccent: secondaryAccent,
    reflectionAccent: secondaryAccent,
    reportsAccent: textMuted,
    settingsAccent: textMuted,
    shadowColor: shadowColor,
  );
}
