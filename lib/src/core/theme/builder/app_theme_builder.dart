part of '../app_theme.dart';

ThemeData _buildThemeData(AppThemeTokens tokens, ColorScheme colorScheme) {
  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: tokens.pageBackground,
    fontFamily: 'Roboto',
    visualDensity: VisualDensity.standard,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: _buildAppBarTheme(tokens),
    textTheme: _buildTextTheme(tokens),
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
