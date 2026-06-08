part of '../stats_screen.dart';

final statsPeriodProvider = StreamProvider.autoDispose
    .family<PeriodStatsReport, StatsPeriodRequest>((ref, request) async* {
      final repo = ref.watch(periodStatsRepositoryProvider);
      await ref.watch(statsSnapshotBackfillProvider.future);
      switch (request.mode) {
        case StatsViewMode.today:
          yield* repo.watchDaily(request.anchor);
        case StatsViewMode.week:
          yield* repo.watchWeekly(request.anchor);
        case StatsViewMode.month:
          yield* repo.watchMonthly(request.anchor);
        case StatsViewMode.calendar:
          yield* repo.watchCalendar(request.anchor);
      }
    });

final statsDayDetailProvider = StreamProvider.autoDispose
    .family<DayDetailReport, DateTime>((ref, day) async* {
      final repo = ref.watch(dayDetailRepositoryProvider);
      await ref.watch(statsSnapshotBackfillProvider.future);
      yield* repo.watchDay(day);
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
