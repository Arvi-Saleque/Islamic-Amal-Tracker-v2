import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/platform/app_platform.dart';
import '../../../../core/theme/app_theme_tokens.dart';

/// A premium, consistent bottom action bar for the Dua Detail sheet.
/// Contains toggle buttons for Favorite, Reminder, and Add to Routine.
class DuaDetailActionBar extends StatelessWidget {
  const DuaDetailActionBar({
    required this.isFavorite,
    required this.hasReminder,
    required this.onFavoriteTap,
    required this.onReminderTap,
    required this.onAddToRoutineTap,
    required this.favoriteLabel,
    required this.reminderLabel,
    required this.addToRoutineLabel,
    required this.accentColor,
    super.key,
  });

  final bool isFavorite;
  final bool hasReminder;
  final VoidCallback onFavoriteTap;
  final VoidCallback onReminderTap;
  final VoidCallback onAddToRoutineTap;
  final String favoriteLabel;
  final String reminderLabel;
  final String addToRoutineLabel;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    // Use gold accent for important action buttons if possible, or fallback to accentColor
    final primaryButtonColor = accentColor;
    final primaryOnColor =
        Colors.white; // Ensure high contrast text on primary buttons

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onFavoriteTap();
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(color: accentColor.withValues(alpha: 0.3)),
                  foregroundColor: accentColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: Icon(
                  isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 18,
                  color: isFavorite ? tokens.dangerColor : accentColor,
                ),
                label: Text(
                  favoriteLabel,
                  style: textTheme.labelLarge?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            // The browser build has no reminders (app_platform.dart).
            if (hasDeviceReminders) ...[
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    onReminderTap();
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: BorderSide(color: accentColor.withValues(alpha: 0.3)),
                    foregroundColor: accentColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    hasReminder
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    size: 18,
                    color: hasReminder ? tokens.warning : accentColor,
                  ),
                  label: Text(
                    reminderLabel,
                    style: textTheme.labelLarge?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        FilledButton.icon(
          onPressed: () {
            HapticFeedback.mediumImpact();
            onAddToRoutineTap();
          },
          style: FilledButton.styleFrom(
            backgroundColor: primaryButtonColor,
            foregroundColor: primaryOnColor,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          icon: const Icon(Icons.playlist_add_rounded, size: 20),
          label: Text(
            addToRoutineLabel,
            style: textTheme.labelLarge?.copyWith(
              color: primaryOnColor,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}
