import 'package:flutter/material.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import 'timeline_amal_menu_button.dart';
import 'timeline_amal_status_badge.dart';

class TimelineAmalContent extends StatelessWidget {
  const TimelineAmalContent({
    required this.item,
    required this.category,
    required this.isCompleted,
    required this.icon,
    required this.onTap,
    required this.onLongPress,
    required this.onEdit,
    required this.onReminder,
    required this.onRemove,
    super.key,
  });

  final TrackerItem item;
  final TrackerCategory? category;
  final bool isCompleted;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onEdit;
  final VoidCallback onReminder;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: PremiumCard(
          selected: isCompleted,
          accent: tokens.amal,
          padding: const EdgeInsets.all(AppSpacing.md),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Row(
            children: [
              PremiumRoundIconBadge(
                icon: icon,
                accent: tokens.amal,
                size: AppIconSizes.badge,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w800,
                        decoration: isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        decorationColor: tokens.amal,
                      ),
                    ),
                    if ((item.description ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        item.description!.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: AppLineHeights.normal,
                        ),
                      ),
                    ],
                    if ((category?.name ?? '').isNotEmpty ||
                        item.reminderEnabled) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if ((category?.name ?? '').isNotEmpty)
                            Text(
                              category!.name,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          if (item.reminderEnabled)
                            Icon(
                              Icons.notifications_active_outlined,
                              size: AppIconSizes.sm,
                              color: tokens.amal,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              TimelineAmalStatusBadge(isCompleted: isCompleted),
              TimelineAmalMenuButton(
                onEdit: onEdit,
                onReminder: onReminder,
                onRemove: onRemove,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
