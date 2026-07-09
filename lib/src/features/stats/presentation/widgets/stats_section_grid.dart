part of '../stats_screen.dart';

class StatsSectionGrid extends StatelessWidget {
  const StatsSectionGrid({required this.stats, super.key});

  final List<StatsSectionStat> stats;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 620;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stats.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isWide ? 3 : 2,
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            childAspectRatio: isWide ? 1.45 : 1.0,
          ),
          itemBuilder: (context, index) {
            return StatsSectionCard(stat: stats[index]);
          },
        );
      },
    );
  }
}

List<StatsSectionStat> statsSectionStats(
  BuildContext context,
  List<CalendarDaySummary> days,
) {
  final l10n = AppLocalizations.of(context);
  final prayerCompleted = days.fold<int>(
    0,
    (sum, day) => sum + day.prayerCompletedCount,
  );
  final prayerTarget = days.fold<int>(
    0,
    (sum, day) => sum + day.prayerTargetCount,
  );
  final amalCompleted = days.fold<int>(
    0,
    (sum, day) => sum + day.amalCompletedCount,
  );
  final amalTarget = days.fold<int>(0, (sum, day) => sum + day.amalTargetCount);
  final dhikrCompleted = days.fold<int>(
    0,
    (sum, day) => sum + day.dhikrCompletedTotal,
  );
  final dhikrTarget = days.fold<int>(
    0,
    (sum, day) => sum + day.dhikrTargetTotal,
  );
  final dhikrDays = days
      .where((day) => day.dhikrCompletedTotal > 0 || day.dhikrTargetTotal > 0)
      .toList();
  final dhikrProgress = dhikrDays.isEmpty
      ? 0.0
      : dhikrDays.fold<double>(
              0.0,
              (sum, day) => sum + day.dhikrAverageProgress,
            ) /
            dhikrDays.length;
  final readingCompletedPlans = days.fold<int>(
    0,
    (sum, day) => sum + day.readingCompletedPlanCount,
  );
  final readingTotalPlans = days.fold<int>(
    0,
    (sum, day) => sum + day.readingTotalPlanCount,
  );
  final readingDays = days
      .where((day) => day.readingTotalPlanCount > 0)
      .toList();
  final readingProgress = readingDays.isEmpty
      ? 0.0
      : readingDays.fold<double>(
              0.0,
              (sum, day) => sum + day.readingAverageProgress,
            ) /
            readingDays.length;

  final reflectionPositive = days.fold<int>(
    0,
    (sum, day) => sum + day.reflectionPositiveCount,
  );
  final reflectionTarget = days.fold<int>(
    0,
    (sum, day) => sum + day.reflectionTotalCount,
  );
  final kazaCompleted = days.fold<int>(
    0,
    (sum, day) => sum + day.kazaCompletedCount,
  );

  return [
    StatsSectionStat(
      type: StatsSectionType.prayer,
      completedLabel: prayerCompleted.toString(),
      targetLabel: prayerTarget.toString(),
      progress: _ratio(prayerCompleted, prayerTarget),
    ),
    StatsSectionStat(
      type: StatsSectionType.dailyAmal,
      completedLabel: amalCompleted.toString(),
      targetLabel: amalTarget.toString(),
      progress: _ratio(amalCompleted, amalTarget),
    ),
    StatsSectionStat(
      type: StatsSectionType.dhikr,
      completedLabel: dhikrCompleted.toString(),
      targetLabel: dhikrTarget.toString(),
      progress: dhikrProgress,
    ),
    StatsSectionStat(
      type: StatsSectionType.reading,
      completedLabel: readingCompletedPlans.toString(),
      targetLabel: readingTotalPlans.toString(),
      progress: readingProgress,
    ),
    StatsSectionStat(
      type: StatsSectionType.reflection,
      completedLabel: reflectionPositive.toString(),
      targetLabel: reflectionTarget.toString(),
      progress: _ratio(reflectionPositive, reflectionTarget),
    ),
    StatsSectionStat(
      type: StatsSectionType.kaza,
      completedLabel: kazaCompleted.toString(),
      targetLabel: l10n.statsSeparate,
      progress: kazaCompleted > 0 ? 1 : 0,
    ),
  ];
}
