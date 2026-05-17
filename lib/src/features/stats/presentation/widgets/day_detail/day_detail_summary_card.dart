part of '../../stats_screen.dart';

class DayDetailSummaryCard extends StatelessWidget {
  const DayDetailSummaryCard({required this.report, super.key});

  final DayDetailReport report;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PremiumProgressCard(
      title: _dateLabel(report.date),
      subtitle: 'Selected day detail',
      icon: Icons.fact_check_outlined,
      accent: tokens.reportsAccent,
      progress: report.summary.overallProgress,
      valueLabel: report.summary.statusCode.replaceAll('_', ' '),
      heroValue: report.summary.progressPercent.toString(),
      heroSuffix: '%',
      heroLabel:
          '${report.summary.completedCount} of ${report.summary.targetCount} completed',
      metrics: [
        PremiumMetricChip(
          icon: Icons.timelapse_rounded,
          label: 'Partial',
          value: report.summary.partialCount.toString(),
          accent: tokens.warningColor,
        ),
        PremiumMetricChip(
          icon: Icons.close_rounded,
          label: 'Missed',
          value: report.summary.missedCount.toString(),
          accent: tokens.dangerColor,
        ),
        PremiumMetricChip(
          icon: Icons.radio_button_unchecked_rounded,
          label: 'Not marked',
          value: report.summary.notMarkedCount.toString(),
          accent: tokens.textMuted,
        ),
      ],
    );
  }
}
