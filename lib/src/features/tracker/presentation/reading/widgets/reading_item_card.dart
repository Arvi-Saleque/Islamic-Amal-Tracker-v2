import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../core/utils/app_time_formatter.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../../routines/presentation/widgets/routine_helpers.dart';
import '../sheets/log_reading_sheet.dart';
import 'reading_helpers.dart';
import 'reading_item_menu.dart';
import '../utils/reading_l10n_helper.dart';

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
    final progress = readingProgressFor(item, log);
    final unit = readingUnitFromValue(log?.unit ?? item.unit);

    final readingType = inferReadingTypeForItem(
      item: item,
      category: category,
      log: log,
    );
    final parsedSlot = RoutineSlot.fromValue(item.routineSlot);

    String? sourceName = log?.sourceName;
    if ((sourceName == null || sourceName.isEmpty) &&
        item.metadataJson != null) {
      try {
        final json = jsonDecode(item.metadataJson!) as Map<String, dynamic>;
        final source = json['sourceName'] as String?;
        if (source != null && source.isNotEmpty) {
          sourceName = source;
        }
      } catch (_) {}
    }

    return PremiumCard(
      onTap: () =>
          showReadingLogSheet(context, date, item, log, category, null),
      padding: const EdgeInsets.all(AppSpacing.md),
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.readingAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: tokens.readingAccent.withValues(
                                alpha: 0.2,
                              ),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            readingType.label(l10n),
                            style: textTheme.bodySmall?.copyWith(
                              color: tokens.readingAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        Text(
                          [
                            category?.name != null
                                ? ReadingL10nHelper.localizeCategoryName(
                                    context,
                                    category!.name,
                                  )
                                : l10n.reading,
                            if (sourceName != null && sourceName.isNotEmpty)
                              sourceName,
                          ].join(' • '),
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
                        if (parsedSlot != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.readingAccent.withValues(
                                alpha: 0.08,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              border: Border.all(
                                color: tokens.readingAccent.withValues(
                                  alpha: 0.15,
                                ),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  routineSlotIcon(parsedSlot),
                                  size: 11,
                                  color: tokens.readingAccent,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  routineSlotLabel(l10n, parsedSlot),
                                  style: textTheme.bodySmall?.copyWith(
                                    color: tokens.readingAccent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 9,
                                  ),
                                ),
                              ],
                            ),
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
            color: tokens.readingAccent,
            height: 6,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppTimeFormatter.localizeDigits(
                    target == 0
                        ? '${numberText(completed)} ${unit.label(l10n)}'
                        : '${numberText(completed)}/${numberText(target)} ${unit.label(l10n)}',
                    l10n.localeName,
                  ),
                  style: textTheme.titleSmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: () => showReadingLogSheet(
                  context,
                  date,
                  item,
                  log,
                  category,
                  null,
                ),
                icon: const Icon(Icons.edit_note_rounded),
                label: Text(l10n.updateProgress),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.readingAccent.withValues(alpha: 0.1),
                  foregroundColor: tokens.readingAccent,
                  elevation: 0,
                ),
              ),
            ],
          ),
          if (log?.note != null && log!.note!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              log!.note!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.3,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
