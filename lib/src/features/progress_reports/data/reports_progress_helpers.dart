part of 'reports_repository.dart';

ProgressMetric _prayerProgress(List<PrayerLog> logs) {
  return _booleanProgress(
    completed: logs.where(_isPrayerCompleted).length,
    total: logs.length,
  );
}

ProgressMetric _booleanProgress({
  required int completed,
  required int total,
  double? ratioOverride,
}) {
  return ProgressMetric(
    completed: completed.toDouble(),
    total: total.toDouble(),
    ratioOverride: ratioOverride,
  );
}

ProgressMetric _numericProgress({
  required double completed,
  required double target,
  double? ratioOverride,
}) {
  return ProgressMetric(
    completed: completed,
    total: target,
    ratioOverride: ratioOverride,
  );
}

ProgressMetric _readingProgress(
  List<TrackerItem> items,
  List<ReadingLog> logs,
) {
  if (items.isEmpty) return _numericProgress(completed: 0, target: 0);

  final logByItemId = {for (final log in logs) log.trackerItemId: log};

  double totalProgress = 0;
  int completedPlans = 0;

  for (final item in items) {
    final log = logByItemId[item.id];
    final completed = log?.completedValue ?? 0.0;
    final target = log?.targetValue ?? item.targetValue ?? 0.0;

    double itemProgress;
    if (target > 0) {
      itemProgress = (completed / target).clamp(0.0, 1.0);
    } else if (target <= 0 && completed > 0) {
      itemProgress = 1.0;
    } else {
      itemProgress = 0.0;
    }

    totalProgress += itemProgress;
    if (itemProgress >= 1.0) {
      completedPlans++;
    }
  }

  final averageProgress = totalProgress / items.length;

  return ProgressMetric(
    completed: completedPlans.toDouble(),
    total: items.length.toDouble(),
    ratioOverride: averageProgress,
  );
}

double _dhikrTarget(List<TrackerItem> items, List<DhikrLog> logs) {
  final logTargetByItemId = {
    for (final log in logs)
      if (log.targetCount != null) log.trackerItemId: log.targetCount!,
  };

  return items.fold<double>(0, (sum, item) {
    final logTarget = logTargetByItemId[item.id];
    if (logTarget != null) {
      return sum + logTarget;
    }
    return sum + (item.targetValue ?? 0);
  });
}

bool _isPrayerActivity(PrayerLog log) {
  if (log.isJumuah) {
    return log.jumuahStatus == JumuahStatus.prayedJumuah.value ||
        log.jumuahStatus == JumuahStatus.prayedDhuhrInstead.value;
  }

  return log.fardStatus == FardStatus.prayed.value ||
      log.fardStatus == FardStatus.kaza.value;
}

bool _isPrayerCompleted(PrayerLog log) {
  if (log.isJumuah) {
    return log.jumuahStatus == JumuahStatus.prayedJumuah.value ||
        log.jumuahStatus == JumuahStatus.prayedDhuhrInstead.value;
  }

  return log.fardStatus == FardStatus.prayed.value ||
      log.fardStatus == FardStatus.kaza.value;
}

bool _isSupportiveReflection(GunahLog log) {
  return log.status == GunahStatus.cleanDay.value ||
      log.status == GunahStatus.resisted.value ||
      log.status == GunahStatus.repented.value;
}
