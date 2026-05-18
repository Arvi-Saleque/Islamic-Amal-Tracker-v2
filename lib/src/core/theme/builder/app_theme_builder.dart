part of '../app_theme.dart';

/// Applies IAM Light / IAM Dark specific token overrides that go beyond what
/// [_ThemePalette] can express with its single-palette fields.
AppThemeTokens _applyPresetOverrides(
  AppThemePreset preset,
  AppThemeTokens base,
) {
  return switch (preset) {
    AppThemePreset.iamLight => base.copyWith(
      homeHeaderBackground: const Color(0xFFFFF8F0),
      homePrayerCardBackground: const Color(0xFF1A3D2B),
      homePrayerCardText: Colors.white,
      homePrayerCardMuted: Colors.white.withValues(alpha: 0.65),
      homeProgressAccent: const Color(0xFFF5A623),
      homeProgressAccentTrack: const Color(0xFF2D5C3F),
      homeContinueCardBackground: const Color(0xFFFFF3E0),
      homeChipBackground: const Color(0xFFF5F5F5),
    ),
    AppThemePreset.iamDark => base.copyWith(
      homeHeaderBackground: const Color(0xFF1A1A2E),
      homePrayerCardBackground: const Color(0xFF0D2618),
      homePrayerCardText: Colors.white,
      homePrayerCardMuted: Colors.white.withValues(alpha: 0.6),
      homeProgressAccent: const Color(0xFFE8A020),
      homeProgressAccentTrack: const Color(0xFF1A3D2B),
      homeContinueCardBackground: const Color(0xFF1E1A14),
      homeChipBackground: const Color(0xFF242424),
    ),
    _ => base,
  };
}

ThemeData _buildThemeData(AppThemeTokens tokens, ColorScheme colorScheme) {
  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: tokens.pageBackground,
    fontFamily: 'HindSiliguri',
    fontFamilyFallback: const ['MehdiEkushey'],
    visualDensity: VisualDensity.standard,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: _buildAppBarTheme(tokens),
    textTheme: _buildTextTheme(tokens).apply(
      fontFamily: 'HindSiliguri',
      fontFamilyFallback: const ['MehdiEkushey'],
    ),
    cardTheme: _buildCardTheme(tokens),
    dividerTheme: _buildDividerTheme(tokens),
    navigationBarTheme: _buildNavigationBarTheme(tokens),
    filledButtonTheme: _buildFilledButtonTheme(tokens),
    outlinedButtonTheme: _buildOutlinedButtonTheme(tokens),
    textButtonTheme: _buildTextButtonTheme(tokens),
    chipTheme: _buildChipTheme(tokens),
    dialogTheme: _buildDialogTheme(tokens),
    bottomSheetTheme: _buildBottomSheetTheme(tokens),
    snackBarTheme: _buildSnackBarTheme(tokens),
    inputDecorationTheme: _buildInputDecorationTheme(tokens),
    listTileTheme: _buildListTileTheme(tokens),
    iconTheme: IconThemeData(color: tokens.textSecondary, size: 22),
    extensions: [tokens],
  );
}
