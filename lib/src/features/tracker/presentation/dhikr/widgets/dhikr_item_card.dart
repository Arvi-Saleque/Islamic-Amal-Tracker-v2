import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import 'dhikr_helpers.dart';
import 'dhikr_item_menu.dart';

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
    final tokens = context.tokens;
    final completed = log?.completedCount ?? 0;
    final target = dhikrTargetFor(item, log);
    final progress = target == 0 ? 0.0 : (completed / target).clamp(0.0, 1.0);

    return PremiumCard(
      selected: selected,
      accent: tokens.dhikrAccent,
      onTap: onSelected,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PremiumRoundBadge(
                icon: dhikrIconForKey(item.iconKey),
                color: selected ? tokens.dhikrAccent : tokens.textSecondary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: selected
                            ? FontWeight.w900
                            : FontWeight.w700,
                        fontFamily: 'HindSiliguri',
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
                            color: tokens.textSecondary,
                            fontFamily: 'HindSiliguri',
                          ),
                        ),
                        if (item.reminderEnabled)
                          Icon(
                            Icons.notifications_active_rounded,
                            size: AppIconSizes.sm,
                            color: selected
                                ? tokens.dhikrAccent
                                : tokens.textSecondary,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              DhikrItemMenu(item: item, reminder: reminder),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Progress',
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textMuted,
                            fontFamily: 'HindSiliguri',
                          ),
                        ),
                        Text(
                          '$completed${target > 0 ? '/$target' : ''}',
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'HindSiliguri',
                          ),
                        ),
                      ],
                    ),
                    if (target > 0) ...[
                      const SizedBox(height: AppSpacing.xs),
                      PremiumProgressBar(
                        progress: progress,
                        color: selected
                            ? tokens.dhikrAccent
                            : tokens.textSecondary,
                        height: 6,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xl),
              Material(
                color: tokens.dhikrAccent.withValues(alpha: 0.1),
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => ref
                      .read(trackerRepositoryProvider)
                      .addDhikrCount(
                        trackerItemId: item.id,
                        date: date,
                        amount: 1,
                        targetCount: target == 0 ? null : target,
                      ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Icon(
                      Icons.add_rounded,
                      color: tokens.dhikrAccent,
                      size: AppIconSizes.lg,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
