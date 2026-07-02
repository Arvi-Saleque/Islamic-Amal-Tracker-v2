import 'package:flutter/material.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../core/utils/app_time_formatter.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import 'reflection_item_card.dart';
import 'reflection_list_title.dart';
import 'status_pill.dart';

class ReflectionDashboard extends StatelessWidget {
  const ReflectionDashboard({
    required this.date,
    required this.items,
    required this.logs,
    required this.categories,
    required this.reminders,
    required this.onAddPressed,
    this.isGratitude = false,
    super.key,
  });

  final DateTime date;
  final List<TrackerItem> items;
  final List<GunahLog> logs;
  final List<TrackerCategory> categories;
  final List<ReminderRule> reminders;
  final VoidCallback onAddPressed;
  final bool isGratitude;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (items.isEmpty) {
      return PremiumEmptyState(
        icon: isGratitude ? Icons.wb_sunny_outlined : Icons.shield_outlined,
        title: l10n.noReflectionItems,
        body: l10n.reflectionEmptySubtitle,
        accentColor: context.tokens.reflectionAccent,
        action: FilledButton.icon(
          onPressed: onAddPressed,
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.addReflection),
          style: FilledButton.styleFrom(
            backgroundColor: context.tokens.reflectionAccent,
            foregroundColor: context.tokens.cardBackground,
          ),
        ),
      );
    }

    final logsByItemId = {for (final log in logs) log.trackerItemId: log};
    final remindersByItemId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };

    final activeItemIds = items.map((e) => e.id).toSet();

    int cleanCount = 0;
    int resistedCount = 0;
    int repentedCount = 0;
    int needsReflectionCount = 0;

    for (final log in logsByItemId.values) {
      if (!activeItemIds.contains(log.trackerItemId)) continue;
      final status = reflectionStatusFromValue(log.status);
      switch (status) {
        case GunahStatus.cleanDay:
          cleanCount++;
          break;
        case GunahStatus.resisted:
          resistedCount++;
          break;
        case GunahStatus.repented:
          repentedCount++;
          break;
        case GunahStatus.needsReflection:
          needsReflectionCount++;
          break;
        default:
          break;
      }
    }

    final supportiveCount = cleanCount + resistedCount + repentedCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReflectionFocusCard(
          context,
          supportiveCount: supportiveCount,
          totalItems: items.length,
          cleanCount: cleanCount,
          resistedCount: resistedCount,
          repentedCount: repentedCount,
          needsReflectionCount: needsReflectionCount,
          isGratitude: isGratitude,
        ),
        const SizedBox(height: AppSpacing.xl),
        ReflectionListTitle(onAddPressed: onAddPressed),
        const SizedBox(height: AppSpacing.md),
        for (final item in items) ...[
          ReflectionItemCard(
            date: date,
            item: item,
            log: logsByItemId[item.id],
            category: _findCategory(categories, item.categoryId),
            reminder: remindersByItemId[item.id],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

Widget _buildReflectionFocusCard(
  BuildContext context, {
  required int supportiveCount,
  required int totalItems,
  required int cleanCount,
  required int resistedCount,
  required int repentedCount,
  required int needsReflectionCount,
  required bool isGratitude,
}) {
  final l10n = AppLocalizations.of(context);
  final textTheme = Theme.of(context).textTheme;
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = context.tokens;
  final progress = totalItems == 0
      ? 0.0
      : (supportiveCount / totalItems).clamp(0.0, 1.0);
  final percent = (progress * 100).round();

  return PremiumCard(
    padding: const EdgeInsets.all(AppSpacing.lg),
    glow: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.lock_outline_rounded,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              size: 14,
            ),
            const SizedBox(width: 4),
            Text(
              l10n.privateByDefault,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              AppTimeFormatter.localizeDigits('$percent%', l10n.localeName),
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: tokens.reflectionAccent,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          isGratitude ? l10n.gratitudeProgress : l10n.reflectionProgress,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          AppTimeFormatter.localizeDigits(
            isGratitude
                ? l10n.gratitudeLoggedCount(supportiveCount, totalItems)
                : l10n.supportiveReflectionCount(supportiveCount, totalItems),
            l10n.localeName,
          ),
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: tokens.reflectionAccent.withValues(alpha: 0.12),
            color: tokens.reflectionAccent,
            minHeight: 6,
          ),
        ),
        if (!isGratitude &&
            (supportiveCount > 0 || needsReflectionCount > 0)) ...[
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (cleanCount > 0)
                _MiniStat(count: cleanCount, status: GunahStatus.cleanDay),
              if (resistedCount > 0)
                _MiniStat(count: resistedCount, status: GunahStatus.resisted),
              if (repentedCount > 0)
                _MiniStat(count: repentedCount, status: GunahStatus.repented),
              if (needsReflectionCount > 0)
                _MiniStat(
                  count: needsReflectionCount,
                  status: GunahStatus.needsReflection,
                ),
            ],
          ),
        ],
      ],
    ),
  );
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.count, required this.status});
  final int count;
  final GunahStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    Color color;
    switch (status) {
      case GunahStatus.cleanDay:
        color = tokens.reflectionAccent;
        break;
      case GunahStatus.resisted:
        color = colorScheme.primary;
        break;
      case GunahStatus.repented:
        color = colorScheme.secondary;
        break;
      case GunahStatus.needsReflection:
      default:
        color = colorScheme.onSurfaceVariant;
        break;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          '${AppTimeFormatter.localizeDigits('$count', l10n.localeName)} ${status.label(l10n)}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

TrackerCategory? _findCategory(List<TrackerCategory> categories, String id) {
  for (final category in categories) {
    if (category.id == id) {
      return category;
    }
  }
  return null;
}
