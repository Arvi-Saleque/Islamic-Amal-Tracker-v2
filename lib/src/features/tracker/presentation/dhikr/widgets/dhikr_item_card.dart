import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import 'count_pill.dart';
import 'dhikr_helpers.dart';

class DhikrItemCard extends ConsumerWidget {
  const DhikrItemCard({
    required this.date,
    required this.item,
    required this.log,
    required this.category,
    required this.reminder,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final DhikrLog? log;
  final TrackerCategory? category;
  final ReminderRule? reminder;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final completed = log?.completedCount ?? 0;
    final target = dhikrTargetFor(item, log);

    return PremiumCard(
      selected: selected,
      accent: tokens.dhikr,
      onTap: onSelected,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          PremiumRoundBadge(
            icon: dhikrIconForKey(item.iconKey),
            color: tokens.dhikr,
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
                      category?.name ?? l10n.dhikr,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (item.reminderEnabled)
                      Icon(
                        Icons.notifications_active_outlined,
                        size: AppIconSizes.sm,
                        color: tokens.dhikr,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          CountPill(completed: completed, target: target, selected: selected),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            onPressed: () => ref
                .read(trackerRepositoryProvider)
                .addDhikrCount(
                  trackerItemId: item.id,
                  date: date,
                  amount: 1,
                  targetCount: target == 0 ? null : target,
                ),
            icon: Icon(Icons.add_circle_rounded, color: tokens.dhikr),
            tooltip: l10n.plusOne,
          ),
        ],
      ),
    );
  }
}
