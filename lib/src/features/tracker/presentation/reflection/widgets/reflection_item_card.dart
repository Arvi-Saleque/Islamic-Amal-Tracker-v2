import 'package:flutter/material.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../sheets/log_reflection_sheet.dart';
import 'reflection_item_menu.dart';
import 'status_pill.dart';

class ReflectionItemCard extends StatelessWidget {
  const ReflectionItemCard({
    required this.date,
    required this.item,
    required this.log,
    required this.category,
    required this.reminder,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final GunahLog? log;
  final TrackerCategory? category;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final status = reflectionStatusFromValue(log?.status);

    return PremiumCard(
      onTap: () => showReflectionLogSheet(context, date, item, log),
      padding: const EdgeInsets.all(AppSpacing.md),
      glow: true,
      child: Row(
        children: [
          PremiumRoundBadge(
            icon: Icons.shield_outlined,
            color: tokens.reflectionAccent,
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
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      category?.name ?? l10n.reflection,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (item.reminderEnabled)
                      Icon(
                        Icons.notifications_active_outlined,
                        size: AppIconSizes.sm,
                        color: tokens.reflectionAccent,
                      ),
                  ],
                ),
                if (log?.note != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    log!.note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          StatusPill(status: status),
          ReflectionItemMenu(item: item, reminder: reminder),
        ],
      ),
    );
  }
}
