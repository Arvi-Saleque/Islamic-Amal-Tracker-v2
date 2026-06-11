part of '../app_theme.dart';

AppBarTheme _buildAppBarTheme(AppThemeTokens tokens) {
  return AppBarTheme(
    centerTitle: false,
    elevation: 0,
    scrolledUnderElevation: 0,
    backgroundColor: tokens.pageBackground,
    foregroundColor: tokens.textPrimary,
    titleTextStyle: TextStyle(
      color: tokens.textPrimary,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
  );
}

CardThemeData _buildCardTheme(AppThemeTokens tokens) {
  return CardThemeData(
    color: tokens.cardBackground,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      side: BorderSide(color: tokens.borderColor),
    ),
  );
}

DividerThemeData _buildDividerTheme(AppThemeTokens tokens) {
  return DividerThemeData(color: tokens.dividerColor, space: 1, thickness: 1);
}

NavigationBarThemeData _buildNavigationBarTheme(AppThemeTokens tokens) {
  return NavigationBarThemeData(
    backgroundColor: tokens.cardBackground,
    indicatorColor: tokens.selectedNavBackground,
    iconTheme: WidgetStateProperty.resolveWith((states) {
      final selected = states.contains(WidgetState.selected);
      return IconThemeData(
        color: selected ? tokens.selectedNavColor : tokens.unselectedNavColor,
      );
    }),
    labelTextStyle: WidgetStateProperty.resolveWith((states) {
      final selected = states.contains(WidgetState.selected);
      return TextStyle(
        color: selected ? tokens.selectedNavColor : tokens.unselectedNavColor,
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w700,
        letterSpacing: 0,
      );
    }),
  );
}

FilledButtonThemeData _buildFilledButtonTheme(AppThemeTokens tokens) {
  return FilledButtonThemeData(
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
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
    ),
  );
}

OutlinedButtonThemeData _buildOutlinedButtonTheme(AppThemeTokens tokens) {
  return OutlinedButtonThemeData(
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
  );
}

TextButtonThemeData _buildTextButtonTheme(AppThemeTokens tokens) {
  return TextButtonThemeData(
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
  );
}

ChipThemeData _buildChipTheme(AppThemeTokens tokens) {
  return ChipThemeData(
    backgroundColor: tokens.cardBackgroundSoft,
    selectedColor: tokens.selectedNavBackground,
    side: BorderSide(color: tokens.borderColor),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.pillRadius),
    ),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
    labelStyle: TextStyle(
      color: tokens.textPrimary,
      fontWeight: FontWeight.w700,
      fontSize: 12.5,
      letterSpacing: 0,
    ),
  );
}

DialogThemeData _buildDialogTheme(AppThemeTokens tokens) {
  return DialogThemeData(
    backgroundColor: tokens.elevatedCardBackground,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.panelRadius),
    ),
  );
}

BottomSheetThemeData _buildBottomSheetTheme(AppThemeTokens tokens) {
  return BottomSheetThemeData(
    backgroundColor: tokens.elevatedCardBackground,
    elevation: 0,
    modalElevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(tokens.panelRadius),
      ),
    ),
  );
}

SnackBarThemeData _buildSnackBarTheme(AppThemeTokens tokens) {
  return SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: const Color(0xFF323232),
    contentTextStyle: const TextStyle(
      color: Colors.white,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    ),
    actionTextColor: tokens.primaryAccent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
  );
}

InputDecorationTheme _buildInputDecorationTheme(AppThemeTokens tokens) {
  return InputDecorationTheme(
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
  );
}

ListTileThemeData _buildListTileTheme(AppThemeTokens tokens) {
  return ListTileThemeData(
    iconColor: tokens.textSecondary,
    textColor: tokens.textPrimary,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
  );
}
