import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/reminders_providers.dart';

class ReminderFilterRail extends ConsumerWidget {
  const ReminderFilterRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final filter = ref.watch(remindersFilterProvider);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterChip(
            label: l10n.allFilter,
            filter: RemindersFilter.all,
            current: filter,
            icon: Icons.all_inclusive_rounded,
          ),
          const SizedBox(width: AppSpacing.sm),
          _FilterChip(
            label: l10n.trackerFilter,
            filter: RemindersFilter.tracker,
            current: filter,
            accent: tokens.amal,
            icon: Icons.checklist_rounded,
          ),
          const SizedBox(width: AppSpacing.sm),
          _FilterChip(
            label: l10n.prayerFilter,
            filter: RemindersFilter.prayer,
            current: filter,
            accent: tokens.prayer,
            icon: Icons.mosque_rounded,
          ),
          const SizedBox(width: AppSpacing.sm),
          _FilterChip(
            label: l10n.duaFilter,
            filter: RemindersFilter.dua,
            current: filter,
            accent: tokens.dua,
            icon: Icons.menu_book_rounded,
          ),
          const SizedBox(width: AppSpacing.sm),
          _FilterChip(
            label: l10n.customFilter,
            filter: RemindersFilter.custom,
            current: filter,
            accent: tokens.primaryAccent,
            icon: Icons.label_rounded,
          ),
          const SizedBox(width: AppSpacing.sm),
          _FilterChip(
            label: l10n.todayFilter,
            filter: RemindersFilter.today,
            current: filter,
            accent: tokens.settingsAccent,
            icon: Icons.today_rounded,
          ),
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
    this.accent,
    this.icon,
  });

  final String label;
  final RemindersFilter filter;
  final RemindersFilter current;
  final Color? accent;
  final IconData? icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final isSelected = filter == current;
    final color = accent ?? tokens.settingsAccent;

    return InkWell(
      onTap: () => ref.read(remindersFilterProvider.notifier).setFilter(filter),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.1)
              : tokens.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color.withValues(alpha: 0.5) : tokens.borderColor,
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: isSelected ? color : tokens.textSecondary,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : tokens.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
