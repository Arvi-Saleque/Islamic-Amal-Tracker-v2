import 'package:flutter/material.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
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
    super.key,
  });

  final DateTime date;
  final List<TrackerItem> items;
  final List<GunahLog> logs;
  final List<TrackerCategory> categories;
  final List<ReminderRule> reminders;
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final logsByItemId = {for (final log in logs) log.trackerItemId: log};
    final remindersByItemId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    final supportiveCount = logs.where((log) {
      final status = reflectionStatusFromValue(log.status);
      return status == GunahStatus.cleanDay ||
          status == GunahStatus.resisted ||
          status == GunahStatus.repented;
    }).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReflectionProgressCard(
          context,
          supportiveCount: supportiveCount,
          totalItems: items.length,
        ),
        const SizedBox(height: AppSpacing.xl),
        if (items.isEmpty)
          PremiumEmptyState(
            icon: Icons.shield_outlined,
            title: l10n.noReflectionItems,
            body: l10n.addFirstReflection,
            accentColor: context.tokens.reflectionAccent,
            action: FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.addReflection),
            ),
          )
        else ...[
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
      ],
    );
  }
}

Widget _buildReflectionProgressCard(
  BuildContext context, {
  required int supportiveCount,
  required int totalItems,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final progress = totalItems == 0
      ? 0.0
      : (supportiveCount / totalItems).clamp(0.0, 1.0);
  final percent = (progress * 100).round();

  return PremiumProgressCard(
    title: l10n.reflectionProgress,
    subtitle: l10n.supportiveReflectionToday,
    progress: progress,
    icon: Icons.auto_graph_rounded,
    accent: tokens.reflectionAccent,
    valueLabel: '$percent%',
    heroValue: '$supportiveCount',
    heroSuffix: '/$totalItems',
    heroLabel: l10n.supportiveReflectionToday,
    backgroundIcon: Icons.shield_outlined,
  );
}

TrackerCategory? _findCategory(List<TrackerCategory> categories, String id) {
  for (final category in categories) {
    if (category.id == id) {
      return category;
    }
  }
  return null;
}
