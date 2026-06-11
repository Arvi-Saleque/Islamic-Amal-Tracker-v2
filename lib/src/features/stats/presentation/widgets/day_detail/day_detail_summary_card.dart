part of '../../stats_screen.dart';

class DayDetailSummaryCard extends StatelessWidget {
  const DayDetailSummaryCard({required this.report, super.key});

  final DayDetailReport report;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return PremiumProgressCard(
      title: _dateLabel(report.date, l10n),
      subtitle: l10n.statsSelectedDayDetail,
      icon: Icons.fact_check_outlined,
      accent: tokens.reportsAccent,
      progress: report.summary.overallProgress,
      valueLabel: _statusText(report.summary.statusCode, l10n),
      heroValue: AppTimeFormatter.localizeDigits(
        report.summary.progressPercent.toString(),
        l10n.localeName,
      ),
      heroSuffix: '%',
      heroLabel: AppTimeFormatter.localizeDigits(
        l10n.statsCompletedOfTarget(
          report.summary.completedCount,
          report.summary.targetCount,
        ),
        l10n.localeName,
      ),
      metrics: [
        PremiumMetricChip(
          icon: Icons.timelapse_rounded,
          label: l10n.statsPartial,
          value: AppTimeFormatter.localizeDigits(
            report.summary.partialCount.toString(),
            l10n.localeName,
          ),
          accent: tokens.warningColor,
        ),
        PremiumMetricChip(
          icon: Icons.close_rounded,
          label: l10n.statsMissed,
          value: AppTimeFormatter.localizeDigits(
            report.summary.missedCount.toString(),
            l10n.localeName,
          ),
          accent: tokens.dangerColor,
        ),
        PremiumMetricChip(
          icon: Icons.radio_button_unchecked_rounded,
          label: l10n.statsNotMarked,
          value: AppTimeFormatter.localizeDigits(
            report.summary.notMarkedCount.toString(),
            l10n.localeName,
          ),
          accent: tokens.textMuted,
        ),
      ],
    );
  }
}
