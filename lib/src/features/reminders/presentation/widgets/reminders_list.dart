import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import 'reminder_ticket_card.dart';

class RemindersList extends ConsumerWidget {
  const RemindersList({required this.rules, super.key});

  final List<ReminderRule> rules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        for (int i = 0; i < rules.length; i++) ...[
          ReminderTicketCard(rule: rules[i]),
          if (i < rules.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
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
