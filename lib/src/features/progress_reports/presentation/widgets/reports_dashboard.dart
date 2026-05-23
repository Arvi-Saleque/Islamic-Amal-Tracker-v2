import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/reports_repository.dart';
import 'report_metric_card.dart';
import 'report_overall_card.dart';
import 'report_period_card.dart';
import 'report_streak_card.dart';
import 'package:go_router/go_router.dart';

class ReportsDashboard extends StatelessWidget {
  const ReportsDashboard({required this.summary, super.key});

  final ReportsSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final dateText = intl.DateFormat.yMMMMEEEEd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(summary.anchorDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReportOverallCard(summary: summary, dateText: dateText),
        const SizedBox(height: AppSpacing.xl),
        _SectionTitle(title: l10n.sectionProgress),
        const SizedBox(height: AppSpacing.md),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
          childAspectRatio: 1.15,
          children: [
            ReportMetricCard(
              icon: Icons.mosque_outlined,
              color: tokens.prayer,
              title: l10n.prayer,
              metric: summary.daily.prayer,
            ),
            ReportMetricCard(
              icon: Icons.checklist_rounded,
              color: tokens.amal,
              title: l10n.amal,
              metric: summary.daily.dailyAmal,
            ),
            ReportMetricCard(
              icon: Icons.repeat_rounded,
              color: tokens.dhikr,
              title: l10n.dhikr,
              metric: summary.daily.dhikr,
            ),
            ReportMetricCard(
              icon: Icons.auto_stories_rounded,
              color: tokens.readingAccent,
              title: l10n.reading,
              metric: summary.daily.reading,
              customLabel: l10n.readingPlansCountLabel(
                _formatVal(summary.daily.reading.completed),
                _formatVal(summary.daily.reading.total),
              ),
            ),
            ReportMetricCard(
              icon: Icons.shield_outlined,
              color: tokens.reflectionAccent,
              title: l10n.reflection,
              metric: summary.daily.reflection,
              customLabel: l10n.supportiveCountLabel(
                _formatVal(summary.daily.reflection.completed),
                _formatVal(summary.daily.reflection.total),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        _SectionTitle(title: l10n.quickReportConsistency),
        const SizedBox(height: AppSpacing.md),
        ReportPeriodCard(
          title: l10n.weekToDate,
          report: summary.week,
          color: tokens.reportsAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        ReportPeriodCard(
          title: l10n.monthToDate,
          report: summary.month,
          color: tokens.reportsAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        ReportStreakCard(streak: summary.streak),
        const SizedBox(height: AppSpacing.xl),
        Center(
          child: TextButton.icon(
            onPressed: () => context.go('/stats'),
            icon: const Icon(Icons.analytics_rounded, size: 16),
            label: Text(l10n.viewDetailsStats),
            style: TextButton.styleFrom(
              foregroundColor: tokens.reportsAccent,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _formatVal(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}
