import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../core/utils/app_time_formatter.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import '../utils/dhikr_l10n_helper.dart';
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
    final isTargetReached = target > 0 && completed >= target;

    final localizedTitle = DhikrL10nHelper.localizeItemTitle(
      context,
      item.title,
    );
    final localizedCategory = category != null
        ? DhikrL10nHelper.localizeCategoryName(context, category!.name)
        : l10n.dhikr;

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
                      localizedTitle,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          localizedCategory,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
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
                          l10n.progress,
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textMuted,
                          ),
                        ),
                        Text(
                          AppTimeFormatter.localizeDigits(
                            '$completed${target > 0 ? '/$target' : ''}',
                            l10n.localeName,
                          ),
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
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
                color: isTargetReached
                    ? tokens.textMuted.withValues(alpha: 0.1)
                    : tokens.dhikrAccent.withValues(alpha: 0.1),
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: isTargetReached
                      ? null
                      : () => ref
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
                      color: isTargetReached
                          ? tokens.textMuted
                          : tokens.dhikrAccent,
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
