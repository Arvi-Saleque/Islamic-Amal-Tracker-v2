import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import 'counter_buttons.dart';
import 'dhikr_helpers.dart';
import 'dhikr_item_menu.dart';

class DhikrCounterPanel extends ConsumerWidget {
  const DhikrCounterPanel({
    required this.date,
    required this.item,
    required this.log,
    required this.category,
    required this.reminder,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final DhikrLog? log;
  final TrackerCategory? category;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final completed = log?.completedCount ?? 0;
    final target = dhikrTargetFor(item, log);
    final progress = target == 0 ? 0.0 : (completed / target).clamp(0.0, 1.0);

    return PremiumPanel(
      accent: tokens.dhikr,
      background: tokens.dhikr.withValues(alpha: 0.08),
      child: Column(
        children: [
          Row(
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
                      style: textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      category?.name ?? l10n.dhikr,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              DhikrItemMenu(item: item, reminder: reminder),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            '$completed',
            style: textTheme.displayLarge?.copyWith(
              color: tokens.dhikr,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            target == 0 ? l10n.noTarget : l10n.ofTarget(target),
            style: textTheme.titleMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          PremiumProgressBar(progress: progress, color: tokens.progressFill),
          const SizedBox(height: AppSpacing.xl),
          CounterButtons(
            onMinusOne: () => _addCount(ref, -1),
            onPlusOne: () => _addCount(ref, 1),
            onPlusTen: () => _addCount(ref, 10),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: () => ref
                .read(trackerRepositoryProvider)
                .setDhikrCount(
                  trackerItemId: item.id,
                  date: date,
                  completedCount: 0,
                  targetCount: target == 0 ? null : target,
                ),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l10n.reset),
          ),
        ],
      ),
    );
  }

  Future<void> _addCount(WidgetRef ref, int amount) {
    final target = dhikrTargetFor(item, log);

    return ref
        .read(trackerRepositoryProvider)
        .addDhikrCount(
          trackerItemId: item.id,
          date: date,
          amount: amount,
          targetCount: target == 0 ? null : target,
        );
  }
}
