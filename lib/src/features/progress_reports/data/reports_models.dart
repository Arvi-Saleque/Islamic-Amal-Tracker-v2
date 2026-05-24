part of 'reports_repository.dart';

class ReportsSummary {
  const ReportsSummary({
    required this.anchorDate,
    required this.daily,
    required this.week,
    required this.month,
    required this.streak,
  });

  final DateTime anchorDate;
  final DailyReport daily;
  final PeriodReport week;
  final PeriodReport month;
  final StreakReport streak;
}

class DailyReport {
  const DailyReport({
    required this.date,
    required this.prayer,
    required this.dailyAmal,
    required this.dhikr,
    required this.reading,
    required this.reflection,
  });

  final DateTime date;
  final ProgressMetric prayer;
  final ProgressMetric dailyAmal;
  final ProgressMetric dhikr;
  final ProgressMetric reading;
  final ProgressMetric reflection;

  double get overallProgress {
    final metrics = [
      prayer,
      dailyAmal,
      dhikr,
      reading,
      reflection,
    ].where((metric) => metric.total > 0).toList(growable: false);
    if (metrics.isEmpty) {
      return 0;
    }
    final total = metrics.fold<double>(0, (sum, metric) => sum + metric.ratio);
    return total / metrics.length;
  }
}

class PeriodReport {
  const PeriodReport({
    required this.startDate,
    required this.endDate,
    required this.activeDays,
    required this.totalDays,
    required this.bestStretch,
  });

  final DateTime startDate;
  final DateTime endDate;
  final int activeDays;
  final int totalDays;
  final int bestStretch;

  double get ratio => totalDays == 0 ? 0 : activeDays / totalDays;
}

class StreakReport {
  const StreakReport({required this.currentDays, required this.bestDays});

  final int currentDays;
  final int bestDays;
}

class ProgressMetric {
  const ProgressMetric({
    required this.completed,
    required this.total,
    this.ratioOverride,
  });

  final double completed;
  final double total;
  final double? ratioOverride;

  double get ratio =>
      ratioOverride ?? (total <= 0 ? 0 : (completed / total).clamp(0, 1));
}
