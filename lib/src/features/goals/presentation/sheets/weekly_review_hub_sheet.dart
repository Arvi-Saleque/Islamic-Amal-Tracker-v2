import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/goals_repository.dart';
import '../../domain/weekly_review_rules.dart';
import '../providers/weekly_review_providers.dart';
import 'weekly_review_sheet.dart';

/// The weekly review place: this week's review, the settings (review day,
/// reminder on/off and time) and the earlier reviews.
Future<void> showWeeklyReviewHubSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => const _WeeklyReviewHubSheet(),
  );
}

String _reviewStatus(AppLocalizations l10n, WeeklyReview? review) {
  if (review?.completedAt != null) return l10n.weeklyReviewStatusDone;
  if (review?.dismissedAt != null) return l10n.weeklyReviewStatusSkipped;
  return l10n.weeklyReviewStatusOpen;
}

class _WeeklyReviewHubSheet extends ConsumerWidget {
  const _WeeklyReviewHubSheet();

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    WeeklyReview review,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.weeklyReviewDelete),
        content: Text(l10n.weeklyReviewDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(goalsRepositoryProvider).deleteReview(review.id);
    }
  }

  Future<void> _pickTime(
    BuildContext context,
    WidgetRef ref,
    int minute,
  ) async {
    final picked = await AppTimePicker.show(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    );
    if (picked == null) return;
    final settings = ref.read(weeklyReviewSettingsNowProvider);
    await saveWeeklyReviewSettings(
      ref,
      settings.copyWith(minute: picked.hour * 60 + picked.minute),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(weeklyReviewSettingsNowProvider);
    final week = ref.watch(currentReviewWeekProvider);
    final byWeek = ref.watch(reviewsByWeekProvider);
    final current = byWeek[week.start];
    final past =
        byWeek.entries.where((e) => e.key.isBefore(week.start)).toList()
          ..sort((a, b) => b.key.compareTo(a.key));
    final locale = l10n.localeName;
    // Monday .. Sunday of any week, for the day names.
    final monday = DateTime(2026, 11, 2);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.weeklyReviewButton,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.lg),
          PremiumCard(
            accent: tokens.primaryAccent,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.weeklyReviewCardTitle,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${weeklyReviewRangeLabel(context, week)} · '
                  '${_reviewStatus(l10n, current)}',
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: PremiumPillButton(
                    label: current?.completedAt != null
                        ? l10n.weeklyReviewEdit
                        : l10n.weeklyReviewStart,
                    leadingIcon: Icons.fact_check_rounded,
                    accentColor: tokens.primaryAccent,
                    onPressed: () => showWeeklyReviewSheet(context, week),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          PremiumSectionTitle(label: l10n.weeklyReviewSettingsTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.weeklyReviewSettingDay,
            style: textTheme.titleSmall,
          ),
          Text(
            l10n.weeklyReviewSettingDayHint,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final day in _weekOrder)
                PremiumSelectablePill(
                  label: DateFormat.E(locale).format(
                    DateTime(monday.year, monday.month, monday.day + day - 1),
                  ),
                  selected: settings.day == day,
                  dense: true,
                  filledWhenSelected: true,
                  onTap: () => saveWeeklyReviewSettings(
                    ref,
                    settings.copyWith(day: day),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.weeklyReviewSettingNotify),
            value: settings.notify,
            onChanged: (value) => saveWeeklyReviewSettings(
              ref,
              settings.copyWith(notify: value),
            ),
          ),
          if (settings.notify)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule_rounded),
              title: Text(l10n.weeklyReviewSettingTime),
              trailing: Text(
                AppTimeFormatter.formatTimeOfDay(
                  TimeOfDay(
                    hour: settings.minute ~/ 60,
                    minute: settings.minute % 60,
                  ),
                  locale,
                ),
                style: textTheme.titleSmall?.copyWith(
                  color: tokens.primaryAccent,
                ),
              ),
              onTap: () => _pickTime(context, ref, settings.minute),
            ),
          if (past.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            PremiumSectionTitle(label: l10n.weeklyReviewPast),
            const SizedBox(height: AppSpacing.sm),
            for (final entry in past) ...[
              PremiumListCard(
                leading: Icon(
                  entry.value.completedAt != null
                      ? Icons.check_circle_rounded
                      : Icons.remove_circle_outline_rounded,
                  color: entry.value.completedAt != null
                      ? tokens.successColor
                      : tokens.textMuted,
                ),
                title: weeklyReviewRangeLabel(context, ReviewWeek(entry.key)),
                subtitle: [
                  _reviewStatus(l10n, entry.value),
                  ?entry.value.wentWell,
                ].join(' · '),
                trailing: IconButton(
                  tooltip: l10n.weeklyReviewDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _delete(context, ref, entry.value),
                ),
                onTap: () =>
                    showWeeklyReviewSheet(context, ReviewWeek(entry.key)),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ],
      ),
    );
  }
}

/// Saturday first, like the default week.
const _weekOrder = [
  DateTime.saturday,
  DateTime.sunday,
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
];
