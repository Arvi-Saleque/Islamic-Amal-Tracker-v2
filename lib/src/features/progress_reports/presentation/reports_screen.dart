import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../prayer/data/prayer_repository.dart';
import '../data/reports_repository.dart';

final reportsBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
  await ref
      .watch(prayerRepositoryProvider)
      .ensurePrayerLogsForDate(DateTime.now());
});

final reportsSummaryProvider = FutureProvider<ReportsSummary>((ref) async {
  await ref.watch(reportsBootstrapProvider.future);
  return ref.watch(reportsRepositoryProvider).loadSummary(DateTime.now());
});

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(reportsSummaryProvider);
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.surfaceMuted,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            const _ReportsHeader(),
            const SizedBox(height: AppSpacing.lg),
            summary.when(
              data: (report) => _ReportsDashboard(summary: report),
              error: (error, _) => _ReportsErrorCard(message: error.toString()),
              loading: () => const _ReportsLoadingCard(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportsHeader extends StatelessWidget {
  const _ReportsHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.reports,
                style: textTheme.headlineMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.reportsSubtitle,
                style: textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        _RoundBadge(icon: Icons.insights_rounded, color: tokens.success),
      ],
    );
  }
}

class _ReportsDashboard extends StatelessWidget {
  const _ReportsDashboard({required this.summary});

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
        _OverallCard(summary: summary, dateText: dateText),
        const SizedBox(height: AppSpacing.xl),
        _SectionTitle(title: l10n.todaysProgress),
        const SizedBox(height: AppSpacing.md),
        _MetricCard(
          icon: Icons.mosque_outlined,
          color: tokens.prayer,
          title: l10n.prayer,
          metric: summary.daily.prayer,
        ),
        const SizedBox(height: AppSpacing.md),
        _MetricCard(
          icon: Icons.checklist_rounded,
          color: tokens.amal,
          title: l10n.amal,
          metric: summary.daily.dailyAmal,
        ),
        const SizedBox(height: AppSpacing.md),
        _MetricCard(
          icon: Icons.repeat_rounded,
          color: tokens.dhikr,
          title: l10n.dhikr,
          metric: summary.daily.dhikr,
        ),
        const SizedBox(height: AppSpacing.md),
        _MetricCard(
          icon: Icons.auto_stories_rounded,
          color: tokens.dua,
          title: l10n.reading,
          metric: summary.daily.reading,
        ),
        const SizedBox(height: AppSpacing.md),
        _MetricCard(
          icon: Icons.shield_outlined,
          color: tokens.warning,
          title: l10n.reflection,
          metric: summary.daily.reflection,
        ),
        const SizedBox(height: AppSpacing.xl),
        _SectionTitle(title: l10n.consistency),
        const SizedBox(height: AppSpacing.md),
        _PeriodCard(
          title: l10n.thisWeek,
          report: summary.week,
          color: tokens.success,
        ),
        const SizedBox(height: AppSpacing.md),
        _PeriodCard(
          title: l10n.thisMonth,
          report: summary.month,
          color: tokens.dua,
        ),
        const SizedBox(height: AppSpacing.md),
        _StreakCard(streak: summary.streak),
      ],
    );
  }
}

class _OverallCard extends StatelessWidget {
  const _OverallCard({required this.summary, required this.dateText});

  final ReportsSummary summary;
  final String dateText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final percent = (summary.daily.overallProgress * 100).round();

    return DecoratedBox(
      decoration: _panelDecoration(context, tokens.success),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Stack(
          children: [
            PositionedDirectional(
              top: -24,
              end: -12,
              child: Icon(
                Icons.auto_graph_rounded,
                color: tokens.success.withValues(alpha: 0.06),
                size: 140,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _RoundBadge(
                      icon: Icons.favorite_rounded,
                      color: tokens.success,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.mercyProgress,
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.success,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  dateText,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: LinearProgressIndicator(
                    minHeight: 10,
                    value: summary.daily.overallProgress,
                    color: tokens.success,
                    backgroundColor: tokens.outlineSubtle,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.reportsMercyNote,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.metric,
  });

  final IconData icon;
  final Color color;
  final String title;
  final ProgressMetric metric;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final percent = (metric.ratio * 100).round();

    return DecoratedBox(
      decoration: _panelDecoration(context, color),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            _RoundBadge(icon: icon, color: color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    metric.total == 0
                        ? l10n.noReportTarget
                        : l10n.reportMetricValue(
                            _numberText(metric.completed),
                            _numberText(metric.total),
                          ),
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      value: metric.ratio,
                      color: color,
                      backgroundColor: tokens.outlineSubtle,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(
              '$percent%',
              style: textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodCard extends StatelessWidget {
  const _PeriodCard({
    required this.title,
    required this.report,
    required this.color,
  });

  final String title;
  final PeriodReport report;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final percent = (report.ratio * 100).round();

    return DecoratedBox(
      decoration: _panelDecoration(context, color),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _RoundBadge(icon: Icons.calendar_month_rounded, color: color),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  '$percent%',
                  style: textTheme.titleLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: LinearProgressIndicator(
                minHeight: 8,
                value: report.ratio,
                color: color,
                backgroundColor: tokens.outlineSubtle,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _SmallStatPill(
                  icon: Icons.check_circle_outline_rounded,
                  color: color,
                  label: l10n.activeDays,
                  value: '${report.activeDays}/${report.totalDays}',
                ),
                _SmallStatPill(
                  icon: Icons.timeline_rounded,
                  color: color,
                  label: l10n.bestStretch,
                  value: l10n.daysCount(report.bestStretch),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak});

  final StreakReport streak;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: _panelDecoration(context, tokens.amal),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            _RoundBadge(
              icon: Icons.local_fire_department_rounded,
              color: tokens.amal,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.comebackStreak,
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.bestStretchValue(streak.bestDays),
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              l10n.daysCount(streak.currentDays),
              style: textTheme.titleLarge?.copyWith(
                color: tokens.amal,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallStatPill extends StatelessWidget {
  const _SmallStatPill({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.outlineSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '$label: $value',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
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

class _RoundBadge extends StatelessWidget {
  const _RoundBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.12),
      foregroundColor: color,
      child: Icon(icon),
    );
  }
}

class _ReportsLoadingCard extends StatelessWidget {
  const _ReportsLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: CircularProgressIndicator(color: context.tokens.success),
        ),
      ),
    );
  }
}

class _ReportsErrorCard extends StatelessWidget {
  const _ReportsErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: colorScheme.error),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colorScheme.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _panelDecoration(BuildContext context, Color accent) {
  final colorScheme = Theme.of(context).colorScheme;

  return BoxDecoration(
    color: colorScheme.surface,
    borderRadius: BorderRadius.circular(AppRadius.md),
    border: Border.all(color: accent.withValues(alpha: 0.25)),
    boxShadow: [
      BoxShadow(
        color: colorScheme.shadow.withValues(alpha: 0.06),
        blurRadius: 14,
        offset: const Offset(0, 5),
      ),
    ],
  );
}

String _numberText(double value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(1);
}
