import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/utils/tracker_edit_date_policy.dart';

class TrackerLastSevenDaysSelector extends StatelessWidget {
  const TrackerLastSevenDaysSelector({
    required this.selectedDate,
    required this.today,
    required this.accent,
    required this.onSelected,
    super.key,
  });

  final DateTime selectedDate;
  final DateTime today;
  final Color accent;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final localeName = l10n.localeName;
    final dates = TrackerEditDatePolicy.editableDates(today);
    final normalizedSelected = AppDateUtils.dateOnly(selectedDate);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        children: [
          for (final date in dates)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _DateOption(
                  date: date,
                  label: AppDateUtils.isSameDate(date, today)
                      ? l10n.today
                      : DateFormat.E(localeName).format(date),
                  dateLabel: AppTimeFormatter.localizeDigits(
                    DateFormat('d/M', localeName).format(date),
                    localeName,
                  ),
                  isSelected: AppDateUtils.isSameDate(date, normalizedSelected),
                  accent: accent,
                  onTap: () => onSelected(date),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DateOption extends StatelessWidget {
  const _DateOption({
    required this.date,
    required this.label,
    required this.dateLabel,
    required this.isSelected,
    required this.accent,
    required this.onTap,
  });

  final DateTime date;
  final String label;
  final String dateLabel;
  final bool isSelected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final semanticDate = DateFormat.yMMMMEEEEd(localeName).format(date);

    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticDate,
      child: Material(
        color: isSelected ? accent : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 2,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: isSelected
                          ? tokens.textInverse
                          : tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    dateLabel,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: isSelected
                          ? tokens.textInverse
                          : tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
