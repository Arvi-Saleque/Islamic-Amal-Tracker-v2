part of '../stats_screen.dart';

final statsPeriodProvider = FutureProvider.autoDispose
    .family<PeriodStatsReport, StatsPeriodRequest>((ref, request) async {
      await ref.watch(statsSnapshotBackfillProvider.future);
      return switch (request.mode) {
        StatsViewMode.today =>
          ref.watch(periodStatsRepositoryProvider).loadDaily(request.anchor),
        StatsViewMode.week =>
          ref.watch(periodStatsRepositoryProvider).loadWeekly(request.anchor),
        StatsViewMode.month =>
          ref.watch(periodStatsRepositoryProvider).loadMonthly(request.anchor),
        StatsViewMode.calendar =>
          ref.watch(periodStatsRepositoryProvider).loadCalendar(request.anchor),
      };
    });

final statsDayDetailProvider = FutureProvider.autoDispose
    .family<DayDetailReport, DateTime>((ref, day) async {
      await ref.watch(statsSnapshotBackfillProvider.future);
      return ref.watch(dayDetailRepositoryProvider).loadDay(day);
    });

class StatsPeriodRequest {
  StatsPeriodRequest({required this.mode, required DateTime anchor})
    : anchor = AppDateUtils.dateOnly(anchor);

  final StatsViewMode mode;
  final DateTime anchor;

  @override
  bool operator ==(Object other) {
    return other is StatsPeriodRequest &&
        other.mode == mode &&
        other.anchor == anchor;
  }

  @override
  int get hashCode => Object.hash(mode, anchor);
}
