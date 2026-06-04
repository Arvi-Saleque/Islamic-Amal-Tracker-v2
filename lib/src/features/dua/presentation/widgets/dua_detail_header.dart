import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../utils/dua_icon_helper.dart';

/// A premium top header for the Dua Detail bottom sheet/window.
/// Displays the drag handle, book category, primary title, and quick action icons.
class DuaDetailHeader extends StatelessWidget {
  const DuaDetailHeader({
    required this.title,
    required this.categoryName,
    required this.iconKey,
    required this.isFavorite,
    required this.hasReminder,
    required this.onFavoriteTap,
    required this.onReminderTap,
    required this.accentColor,
    required this.favoriteTooltip,
    required this.reminderTooltip,
    super.key,
  });

  final String title;
  final String categoryName;
  final String iconKey;
  final bool isFavorite;
  final bool hasReminder;
  final VoidCallback onFavoriteTap;
  final VoidCallback onReminderTap;
  final Color accentColor;
  final String favoriteTooltip;
  final String reminderTooltip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        border: Border(
          bottom: BorderSide(
            color: tokens.borderColor,
            width: 1.0,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: tokens.textSecondary.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Premium Category Icon Badge
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Icon(
                    duaIconForKey(iconKey),
                    color: accentColor,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              // Title and Category Labels
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: accentColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Favorite Toggle Button
              IconButton(
                tooltip: favoriteTooltip,
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onFavoriteTap();
                },
                icon: Icon(
                  isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isFavorite ? tokens.dangerColor : tokens.textSecondary,
                  size: 22,
                ),
              ),
              // Reminder Toggle Button
              IconButton(
                tooltip: reminderTooltip,
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onReminderTap();
                },
                icon: Icon(
                  hasReminder
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: hasReminder ? tokens.warning : tokens.textSecondary,
                  size: 22,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
