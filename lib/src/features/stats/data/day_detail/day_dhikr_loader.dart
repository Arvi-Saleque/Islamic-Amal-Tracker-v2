part of 'day_detail_repository.dart';

Future<List<DayDhikrRecord>> _loadDhikrRecords(
  AppDatabase database,
  DateTime day,
) async {
  final items = await _loadActiveItems(database, TrackerSection.dhikr, day);
  final categories = await _loadCategoriesById(database);
  final logs =
      await (database.select(database.dhikrLogs)..where(
            (log) => log.logDate.equalsValue(day) & log.deletedAt.isNull(),
          ))
          .get();
  final logsByItemId = {for (final log in logs) log.trackerItemId: log};

  return [
    for (final item in items)
      _dhikrRecordFromItem(
        item,
        categories[item.categoryId],
        logsByItemId[item.id],
      ),
    for (final log in logs)
      if (!items.any((item) => item.id == log.trackerItemId))
        _dhikrRecordFromLog(log),
  ];
}

DayDhikrRecord _dhikrRecordFromItem(
  TrackerItem item,
  TrackerCategory? category,
  DhikrLog? log,
) {
  final targetCount = log?.targetCount ?? item.targetValue?.round();
  final completedCount = log?.completedCount ?? 0;
  final progress = _progress(
    completedCount.toDouble(),
    targetCount?.toDouble(),
  );
  final isCompleted = targetCount != null && targetCount > 0
      ? completedCount >= targetCount
      : completedCount > 0;

  return DayDhikrRecord(
    trackerItemId: item.id,
    title: log?.itemTitleSnapshot ?? log?.snapshotItemTitle ?? item.title,
    categoryName:
        log?.categoryNameSnapshot ??
        log?.snapshotItemCategoryName ??
        category?.name,
    iconKey: log?.iconKeySnapshot ?? log?.snapshotItemIconKey ?? item.iconKey,
    colorToken:
        log?.colorTokenSnapshot ??
        log?.snapshotItemColorToken ??
        item.colorToken,
    completedCount: completedCount,
    targetCount: targetCount,
    sessionCount: log?.sessionCount ?? 0,
    progress: progress,
    isCompleted: isCompleted,
    isPartial: !isCompleted && completedCount > 0,
    unit: log?.unitSnapshot ?? log?.snapshotUnit ?? item.unit ?? 'times',
    loggedAt: log?.loggedAt,
    completedAt: log?.completedAt,
  );
}

DayDhikrRecord _dhikrRecordFromLog(DhikrLog log) {
  final progress = _progress(
    log.completedCount.toDouble(),
    log.targetCount?.toDouble(),
  );
  final isCompleted = log.targetCount != null && log.targetCount! > 0
      ? log.completedCount >= log.targetCount!
      : log.completedCount > 0;

  return DayDhikrRecord(
    trackerItemId: log.trackerItemId,
    title: log.itemTitleSnapshot ?? log.snapshotItemTitle ?? log.trackerItemId,
    categoryName: log.categoryNameSnapshot ?? log.snapshotItemCategoryName,
    iconKey: log.iconKeySnapshot ?? log.snapshotItemIconKey,
    colorToken: log.colorTokenSnapshot ?? log.snapshotItemColorToken,
    completedCount: log.completedCount,
    targetCount: log.targetCount,
    sessionCount: log.sessionCount,
    progress: progress,
    isCompleted: isCompleted,
    isPartial: !isCompleted && log.completedCount > 0,
    unit: log.unitSnapshot ?? log.snapshotUnit ?? 'times',
    loggedAt: log.loggedAt,
    completedAt: log.completedAt,
  );
}
