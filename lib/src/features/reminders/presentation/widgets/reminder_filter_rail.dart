import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/reminder_repository.dart';
import '../providers/reminders_providers.dart';

class ReminderFilterRail extends ConsumerWidget {
  const ReminderFilterRail({super.key});

  int _countForFilter(List<ReminderRule> rules, RemindersFilter filter) {
    final today = DateTime.now().weekday;
    return rules.where((rule) {
      switch (filter) {
        case RemindersFilter.all:
          return true;
        case RemindersFilter.tracker:
          return rule.targetType == ReminderTargetType.trackerItem.value;
        case RemindersFilter.prayer:
          return rule.targetType == ReminderTargetType.prayer.value;
        case RemindersFilter.dua:
          return rule.targetType == ReminderTargetType.duaEntry.value;
        case RemindersFilter.custom:
          return rule.targetType == ReminderTargetType.custom.value;
        case RemindersFilter.today:
          return rule.daysOfWeek == null ||
              rule.daysOfWeek!.isEmpty ||
              decodeReminderDaysOfWeek(rule.daysOfWeek).contains(today);
      }
    }).length;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final filter = ref.watch(remindersFilterProvider);
    final rules = ref.watch(allRemindersProvider).asData?.value ?? [];

    final chips = [
      (
        label: l10n.allFilter,
        filter: RemindersFilter.all,
        accent: tokens.settingsAccent,
        icon: Icons.all_inclusive_rounded,
      ),
      (
        label: l10n.prayerFilter,
        filter: RemindersFilter.prayer,
        accent: tokens.prayer,
        icon: Icons.mosque_rounded,
      ),
      (
        label: l10n.trackerFilter,
        filter: RemindersFilter.tracker,
        accent: tokens.amal,
        icon: Icons.checklist_rounded,
      ),
      (
        label: l10n.duaFilter,
        filter: RemindersFilter.dua,
        accent: tokens.dua,
        icon: Icons.menu_book_rounded,
      ),
      (
        label: l10n.customFilter,
        filter: RemindersFilter.custom,
        accent: tokens.primaryAccent,
        icon: Icons.label_rounded,
      ),
      (
        label: l10n.todayFilter,
        filter: RemindersFilter.today,
        accent: tokens.settingsAccent,
        icon: Icons.today_rounded,
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            _FilterChip(
              label: chips[i].label,
              filter: chips[i].filter,
              current: filter,
              accent: chips[i].accent,
              icon: chips[i].icon,
              count: _countForFilter(rules, chips[i].filter),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends ConsumerWidget {
  const _FilterChip({
    required this.label,
    required this.filter,
    required this.current,
    required this.accent,
    required this.icon,
    required this.count,
  });

  final String label;
  final RemindersFilter filter;
  final RemindersFilter current;
  final Color accent;
  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final isSelected = filter == current;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () =>
            ref.read(remindersFilterProvider.notifier).setFilter(filter),
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? accent : tokens.cardBackgroundSoft,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? accent
                  : tokens.borderStrongColor.withValues(alpha: 0.4),
              width: isSelected ? 1.5 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected
                    ? tokens.pageBackground
                    : tokens.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? tokens.pageBackground
                      : tokens.textSecondary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? tokens.pageBackground.withValues(alpha: 0.2)
                        : accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    count.toString(),
                    style: TextStyle(
                      color: isSelected ? tokens.pageBackground : accent,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
