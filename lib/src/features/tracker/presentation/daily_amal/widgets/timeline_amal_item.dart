import 'package:flutter/material.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../models/daily_amal_item_action.dart';

class TimelineAmalItem extends StatelessWidget {
  const TimelineAmalItem({
    required this.item,
    required this.category,
    required this.isCompleted,
    required this.isFirst,
    required this.isLast,
    required this.onEdit,
    required this.onReminder,
    required this.onRemove,
    required this.onChanged,
    super.key,
  });

  final TrackerItem item;
  final TrackerCategory? category;
  final bool isCompleted;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onEdit;
  final VoidCallback onReminder;
  final VoidCallback onRemove;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 2,
                    color: isFirst
                        ? tokens.cardBackground.withValues(alpha: 0)
                        : tokens.outlineSubtle,
                  ),
                ),
                PremiumTimelineCheck(
                  isCompleted: isCompleted,
                  onTap: () => onChanged(!isCompleted),
                  accent: tokens.amal,
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast
                        ? tokens.cardBackground.withValues(alpha: 0)
                        : tokens.outlineSubtle,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: PremiumCard(
                selected: isCompleted,
                accent: tokens.amal,
                padding: const EdgeInsets.all(AppSpacing.md),
                onTap: () => onChanged(!isCompleted),
                onLongPress: onEdit,
                child: Row(
                  children: [
                    PremiumRoundIconBadge(
                      icon: dailyAmalIconForKey(item.iconKey),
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
                    PremiumSelectablePill(
                      label: isCompleted ? l10n.done : l10n.pending,
                      selected: isCompleted,
                      accent: isCompleted
                          ? tokens.amal
                          : colorScheme.onSurfaceVariant,
                      icon: isCompleted
                          ? Icons.check_rounded
                          : Icons.schedule_rounded,
                      dense: true,
                    ),
                    PopupMenuButton<DailyAmalItemAction>(
                      tooltip: '',
                      icon: Icon(
                        Icons.chevron_right_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      onSelected: (action) {
                        switch (action) {
                          case DailyAmalItemAction.edit:
                            onEdit();
                          case DailyAmalItemAction.reminder:
                            onReminder();
                          case DailyAmalItemAction.remove:
                            onRemove();
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: DailyAmalItemAction.edit,
                          child: Text(l10n.edit),
                        ),
                        PopupMenuItem(
                          value: DailyAmalItemAction.reminder,
                          child: Text(l10n.reminder),
                        ),
                        PopupMenuItem(
                          value: DailyAmalItemAction.remove,
                          child: Text(l10n.archive),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

IconData dailyAmalIconForKey(String iconKey) {
  return switch (iconKey) {
    'repeat' => Icons.repeat_rounded,
    'menu_book' => Icons.menu_book_rounded,
    'lock' => Icons.lock_outline_rounded,
    'school' => Icons.school_outlined,
    _ => Icons.checklist_rounded,
  };
}
