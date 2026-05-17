part of 'reports_repository.dart';

ProgressMetric _prayerProgress(List<PrayerLog> logs) {
  return _booleanProgress(
    completed: logs.where(_isPrayerCompleted).length,
    total: logs.length,
  );
}

ProgressMetric _booleanProgress({required int completed, required int total}) {
  return ProgressMetric(
    completed: completed.toDouble(),
    total: total.toDouble(),
  );
}

ProgressMetric _numericProgress({
  required double completed,
  required double target,
}) {
  return ProgressMetric(completed: completed, total: target);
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

double _readingTarget(List<TrackerItem> items, List<ReadingLog> logs) {
  final logTargetByItemId = {
    for (final log in logs)
      if (log.targetValue != null) log.trackerItemId: log.targetValue!,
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
