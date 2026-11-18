part of 'day_detail_repository.dart';

Future<List<DayAmalRecord>> _loadAmalRecords(
  AppDatabase database,
  DateTime day,
) async {
  final items = await _loadActiveItems(database, TrackerSection.dailyAmal, day);
  final categories = await _loadCategoriesById(database);
  final logs =
      await (database.select(database.dailyAmalLogs)..where(
            (log) =>
                log.logDate.equalsValue(day) &
                log.deletedAt.isNull() &
                // Routine habits are not amal.
                notRoutineHabitItem(database, log.trackerItemId),
          ))
          .get();
  final logsByItemId = {for (final log in logs) log.trackerItemId: log};
  final loggedItemIds = logs.map((log) => log.trackerItemId).toSet();
  final records = <DayAmalRecord>[
    for (final item in items)
      _amalRecordFromItem(
        item,
        categories[item.categoryId],
        logsByItemId[item.id],
      ),
    for (final log in logs)
      if (!items.any((item) => item.id == log.trackerItemId))
        _amalRecordFromLog(log),
  ];

  records.sort((first, second) {
    final firstLogged = loggedItemIds.contains(first.trackerItemId);
    final secondLogged = loggedItemIds.contains(second.trackerItemId);
    if (firstLogged != secondLogged) return firstLogged ? -1 : 1;
    return first.title.compareTo(second.title);
  });
  return records;
}

DayAmalRecord _amalRecordFromItem(
  TrackerItem item,
  TrackerCategory? category,
  DailyAmalLog? log,
) {
  final completedValue =
      log?.completedValue ?? (log?.isCompleted ?? false ? 1.0 : 0.0);
  final targetValue = log?.targetValueSnapshot ?? item.targetValue;
  final isCompleted = targetValue != null && targetValue > 0
      ? completedValue >= targetValue || (log?.isCompleted ?? false)
      : log?.isCompleted ?? false;
  final progress = targetValue != null && targetValue > 0
      ? _progress(completedValue, targetValue)
      : isCompleted
      ? 1.0
      : 0.0;

  return DayAmalRecord(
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
    trackerType:
        log?.trackerTypeSnapshot ??
        log?.snapshotTrackerType ??
        item.trackerType,
    completedValue: completedValue,
    targetValue: targetValue,
    unit: log?.unitSnapshot ?? log?.snapshotUnit ?? item.unit,
    isCompleted: isCompleted,
    isPartial:
        targetValue != null &&
        targetValue > 0 &&
        completedValue > 0 &&
        completedValue < targetValue,
    progress: progress,
    note: log?.note,
    loggedAt: log?.loggedAt,
    completedAt: log?.completedAt,
  );
}

DayAmalRecord _amalRecordFromLog(DailyAmalLog log) {
  final completedValue = log.completedValue ?? (log.isCompleted ? 1.0 : 0.0);
  final targetValue = log.targetValueSnapshot ?? log.snapshotTargetValue;
  final isCompleted = targetValue != null && targetValue > 0
      ? completedValue >= targetValue || log.isCompleted
      : log.isCompleted;
  final progress = targetValue != null && targetValue > 0
      ? _progress(completedValue, targetValue)
      : isCompleted
      ? 1.0
      : 0.0;

  return DayAmalRecord(
    trackerItemId: log.trackerItemId,
    title: log.itemTitleSnapshot ?? log.snapshotItemTitle ?? log.trackerItemId,
    categoryName: log.categoryNameSnapshot ?? log.snapshotItemCategoryName,
    iconKey: log.iconKeySnapshot ?? log.snapshotItemIconKey,
    colorToken: log.colorTokenSnapshot ?? log.snapshotItemColorToken,
    trackerType:
        log.trackerTypeSnapshot ??
        log.snapshotTrackerType ??
        TrackerType.boolean.value,
    completedValue: completedValue,
    targetValue: targetValue,
    unit: log.unitSnapshot ?? log.snapshotUnit,
    isCompleted: isCompleted,
    isPartial:
        targetValue != null &&
        targetValue > 0 &&
        completedValue > 0 &&
        completedValue < targetValue,
    progress: progress,
    note: log.note,
    loggedAt: log.loggedAt,
    completedAt: log.completedAt,
  );
}
