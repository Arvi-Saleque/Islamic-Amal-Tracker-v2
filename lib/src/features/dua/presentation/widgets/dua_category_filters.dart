import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/selected_dua_filter_controller.dart';

class DuaCategoryFilters extends StatelessWidget {
  const DuaCategoryFilters({
    required this.categories,
    required this.selectedFilter,
    required this.favoriteCount,
    required this.onSelected,
    super.key,
  });

  final List<DuaCategory> categories;
  final String? selectedFilter;
  final int favoriteCount;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    // Define all filter items as folders
    final items = [
      (
        id: null as String?,
        label: l10n.allDuas,
        icon: Icons.apps_rounded,
        isEnabled: true,
      ),
      (
        id: favoriteDuaFilterId,
        label: l10n.favoriteDuas,
        icon: Icons.favorite_rounded,
        isEnabled: favoriteCount > 0,
      ),
      ...categories.map(
        (c) => (
          id: c.id as String?,
          label: c.name,
          icon: duaIconForKey(c.iconKey),
          isEnabled: true,
        ),
      ),
    ];

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final item = items[index];
          if (!item.isEnabled) return const SizedBox.shrink();

          final isSelected = selectedFilter == item.id;

          final bgColor = isSelected
              ? tokens.duaAccent.withValues(alpha: 0.15)
              : tokens.cardBackground;
          final borderColor = isSelected
              ? tokens.duaAccent
              : tokens.borderColor;
          final textColor = isSelected ? tokens.dua : tokens.textSecondary;
          final iconColor = isSelected ? tokens.dua : tokens.textMuted;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            margin: const EdgeInsets.symmetric(vertical: 2.0),
            child: Material(
              color: bgColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(tokens.cardRadius),
                  topRight: Radius.circular(tokens.cardRadius),
                  bottomLeft: Radius.circular(
                    isSelected ? AppRadius.sm : tokens.cardRadius,
                  ),
                  bottomRight: Radius.circular(
                    isSelected ? AppRadius.sm : tokens.cardRadius,
                  ),
                ),
                side: BorderSide(
                  color: borderColor,
                  width: isSelected ? 1.5 : 1.0,
                ),
              ),
              elevation: isSelected ? 2 : 0,
              shadowColor: tokens.duaAccent.withValues(alpha: 0.2),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onSelected(item.id);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.icon, size: 16, color: iconColor),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        item.label,
                        style: textTheme.labelLarge?.copyWith(
                          color: textColor,
                          fontWeight: isSelected
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                      if (item.id == favoriteDuaFilterId &&
                          favoriteCount > 0) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? tokens.dua
                                : tokens.cardBackgroundSoft,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            '$favoriteCount',
                            style: textTheme.labelSmall?.copyWith(
                              color: isSelected
                                  ? tokens.textInverse
                                  : tokens.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

IconData duaIconForKey(String iconKey) {
  return switch (iconKey) {
    'auto_awesome' => Icons.auto_awesome_rounded,
    'brightness_3' => Icons.brightness_3_rounded,
    'school' => Icons.school_outlined,
    'menu_book' => Icons.menu_book_rounded,
    _ => Icons.volunteer_activism_rounded,
  };
}
