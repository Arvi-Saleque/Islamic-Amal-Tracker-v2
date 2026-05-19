import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/reminders_providers.dart';
import 'reminder_schedule_helpers.dart';
import 'reminder_ticket_card.dart';

class RemindersList extends ConsumerWidget {
  const RemindersList({required this.rules, super.key});

  final List<ReminderRule> rules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(remindersFilterProvider);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final categories =
        ref.watch(reminderCategoriesProvider).asData?.value ??
        const <ReminderCategory>[];

    if (filter == RemindersFilter.all) {
      final todayRules = rules
          .where(isReminderScheduledForToday)
          .toList(growable: false);
      final prayerLinked = rules
          .where(
            (r) => !isReminderScheduledForToday(r) && isPrayerLinkedReminder(r),
          )
          .toList(growable: false);
      final customPersonal = rules
          .where(
            (r) =>
                !isReminderScheduledForToday(r) &&
                !isPrayerLinkedReminder(r) &&
                isCustomOrPersonalReminder(r),
          )
          .toList(growable: false);
      final otherRules = rules
          .where(
            (r) =>
                !isReminderScheduledForToday(r) &&
                !isPrayerLinkedReminder(r) &&
                !isCustomOrPersonalReminder(r),
          )
          .toList(growable: false);

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (todayRules.isNotEmpty)
            _ReminderSection(
              title: l10n.scheduledToday,
              rules: todayRules,
              categories: categories,
              tokens: tokens,
              accent: tokens.amal,
            ),
          if (prayerLinked.isNotEmpty)
            _ReminderSection(
              title: l10n.prayerLinked,
              rules: prayerLinked,
              categories: categories,
              tokens: tokens,
              accent: tokens.prayer,
            ),
          if (customPersonal.isNotEmpty)
            _ReminderSection(
              title: l10n.customAndPersonal,
              rules: customPersonal,
              categories: categories,
              tokens: tokens,
              accent: tokens.primaryAccent,
            ),
          if (otherRules.isNotEmpty)
            _ReminderSection(
              title: l10n.otherReminders,
              rules: otherRules,
              categories: categories,
              tokens: tokens,
              accent: tokens.settingsAccent,
            ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ReminderSection(
          title: l10n.allFilter,
          rules: rules,
          categories: categories,
          tokens: tokens,
          accent: tokens.settingsAccent,
          compact: true,
        ),
      ],
    );
  }
}

class _ReminderSection extends StatelessWidget {
  const _ReminderSection({
    required this.title,
    required this.rules,
    required this.categories,
    required this.tokens,
    required this.accent,
    this.compact = false,
  });

  final String title;
  final List<ReminderRule> rules;
  final List<ReminderCategory> categories;
  final AppThemeTokens tokens;
  final Color accent;
  final bool compact;

  ReminderCategory? _categoryFor(ReminderRule rule) {
    final categoryId = rule.categoryId;
    if (categoryId == null) return null;
    for (final category in categories) {
      if (category.id == categoryId) return category;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? AppSpacing.lg : AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 16,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [accent, accent.withValues(alpha: 0.3)],
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: accent.withValues(alpha: 0.2)),
                  ),
                  child: Text(
                    rules.length.toString(),
                    style: TextStyle(
                      color: accent,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 1.5,
            margin: const EdgeInsets.only(
              left: 4,
              right: 4,
              bottom: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  accent.withValues(alpha: 0.35),
                  accent.withValues(alpha: 0.05),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          for (int i = 0; i < rules.length; i++) ...[
            ReminderTicketCard(
              rule: rules[i],
              category: _categoryFor(rules[i]),
            ),
            if (i < rules.length - 1) const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

String shortWeekdayLabel(BuildContext context, int weekday) {
  final l10n = AppLocalizations.of(context);
  final isBn = l10n.localeName.startsWith('bn');
  if (isBn) {
    return switch (weekday) {
      DateTime.monday => 'সোম',
      DateTime.tuesday => 'মঙ্গল',
      DateTime.wednesday => 'বুধ',
      DateTime.thursday => 'বৃহঃ',
      DateTime.friday => 'শুক্র',
      DateTime.saturday => 'শনি',
      DateTime.sunday => 'রবি',
      _ => '',
    };
  } else {
    return switch (weekday) {
      DateTime.monday => 'Mon',
      DateTime.tuesday => 'Tue',
      DateTime.wednesday => 'Wed',
      DateTime.thursday => 'Thu',
      DateTime.friday => 'Fri',
      DateTime.saturday => 'Sat',
      DateTime.sunday => 'Sun',
      _ => '',
    };
  }
}

String getLocalizedCategoryName(BuildContext context, String name) {
  final l10n = AppLocalizations.of(context);
  return switch (name.toLowerCase()) {
    'personal' => l10n.personal,
    'worship' => l10n.worship,
    'study' => l10n.study,
    'family' => l10n.family,
    'finance' => l10n.finance,
    'health' => l10n.health,
    'other' => l10n.other,
    _ => name,
  };
}
