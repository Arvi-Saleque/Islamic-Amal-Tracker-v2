import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../sheets/log_reading_sheet.dart';
import 'reading_helpers.dart';
import 'reading_item_menu.dart';

class ReadingItemCard extends ConsumerWidget {
  const ReadingItemCard({
    required this.date,
    required this.item,
    required this.log,
    required this.category,
    required this.reminder,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final ReadingLog? log;
  final TrackerCategory? category;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final completed = log?.completedValue ?? 0;
    final target = readingTargetFor(item, log);
    final progress = target == 0 ? 0.0 : (completed / target).clamp(0.0, 1.0);
    final unit = readingUnitFromValue(log?.unit ?? item.unit);

    return PremiumCard(
      onTap: () => showReadingLogSheet(context, date, item, log),
      padding: const EdgeInsets.all(AppSpacing.md),
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundBadge(
                icon: Icons.menu_book_rounded,
                color: tokens.readingAccent,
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
                          category?.name ?? l10n.reading,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (item.reminderEnabled)
                          Icon(
                            Icons.notifications_active_outlined,
                            size: AppIconSizes.sm,
                            color: tokens.readingAccent,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              ReadingItemMenu(item: item, reminder: reminder),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          PremiumProgressBar(
            progress: progress,
            color: tokens.progressFill,
            height: 8,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  target == 0
                      ? '${numberText(completed)} ${unit.label(l10n)}'
                      : '${numberText(completed)}/${numberText(target)} ${unit.label(l10n)}',
                  style: textTheme.titleSmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: () => showReadingLogSheet(context, date, item, log),
                icon: const Icon(Icons.edit_note_rounded),
                label: Text(l10n.updateProgress),
              ),
            ],
          ),
          if (log?.sourceName != null || log?.note != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              [
                if (log?.sourceName != null) log!.sourceName!,
                if (log?.note != null) log!.note!,
              ].join(' - '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
