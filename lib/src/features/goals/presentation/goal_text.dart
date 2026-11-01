import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../domain/goal_rules.dart';

String goalDigits(AppLocalizations l10n, int value) =>
    AppTimeFormatter.localizeDigits('$value', l10n.localeName);

/// "3 days left" / "Due today" / "2 days late" for a target date, or null.
String? goalDueLabel(AppLocalizations l10n, DateTime? target, DateTime today) {
  final left = goalDaysLeft(target, today);
  if (left == null) return null;
  if (left == 0) return l10n.goalsDueToday;
  if (left > 0) return l10n.goalsDaysLeft(goalDigits(l10n, left));
  return l10n.goalsDaysLate(goalDigits(l10n, -left));
}

/// "Today" / "Tomorrow" / a short date.
String goalDayLabel(BuildContext context, DateTime day, DateTime today) {
  final l10n = AppLocalizations.of(context);
  final left = goalDaysLeft(day, today)!;
  if (left == 0) return l10n.taskToday;
  if (left == 1) return l10n.taskTomorrow;
  return MaterialLocalizations.of(context).formatShortMonthDay(day);
}
