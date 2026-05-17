part of '../stats_screen.dart';

final statsPeriodProvider = FutureProvider.autoDispose
    .family<PeriodStatsReport, StatsPeriodRequest>((ref, request) async {
      await ref.watch(statsSnapshotBackfillProvider.future);
      final repository = ref.watch(periodStatsRepositoryProvider);
      return switch (request.mode) {
        StatsViewMode.daily => repository.loadDaily(request.anchor),
        StatsViewMode.weekly => repository.loadWeekly(request.anchor),
        StatsViewMode.monthly => repository.loadMonthly(request.anchor),
        StatsViewMode.calendar => repository.loadMonthly(request.anchor),
      };
    });

final statsCalendarMonthProvider = FutureProvider.autoDispose
    .family<List<CalendarDaySummary>, DateTime>((ref, month) async {
      await ref.watch(statsSnapshotBackfillProvider.future);
      return ref
          .watch(calendarStatsRepositoryProvider)
          .loadCalendarMonth(month);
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
