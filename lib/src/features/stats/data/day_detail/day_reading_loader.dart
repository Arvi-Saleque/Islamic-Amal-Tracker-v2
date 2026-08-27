part of 'day_detail_repository.dart';

Future<List<DayReadingRecord>> _loadReadingRecords(
  AppDatabase database,
  DateTime day,
) async {
  final items = await _loadActiveItems(database, TrackerSection.reading, day);
  final categories = await _loadCategoriesById(database);
  final logs =
      await (database.select(database.readingLogs)..where(
            (log) => log.logDate.equalsValue(day) & log.deletedAt.isNull(),
          ))
          .get();
  final logsByItemId = {for (final log in logs) log.trackerItemId: log};

  return [
    for (final item in items)
      _readingRecordFromItem(
        item,
        categories[item.categoryId],
        logsByItemId[item.id],
      ),
    for (final log in logs)
      if (!items.any((item) => item.id == log.trackerItemId))
        _readingRecordFromLog(log),
  ];
}

DayReadingRecord _readingRecordFromItem(
  TrackerItem item,
  TrackerCategory? category,
  ReadingLog? log,
) {
  final completedValue = log?.completedValue ?? 0.0;
  final targetValue =
      log?.targetValueSnapshot ?? log?.targetValue ?? item.targetValue;
  final unit = log?.unitSnapshot ?? log?.unit ?? item.unit;
  final progress = _progress(completedValue, targetValue);
  final isCompleted =
      targetValue != null && targetValue > 0 && completedValue >= targetValue;

  return DayReadingRecord(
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
    completedValue: completedValue,
    targetValue: targetValue,
    unit: unit,
    pagesRead: unit == ReadingUnit.pages.value ? completedValue.round() : null,
    minutesRead: unit == ReadingUnit.minutes.value
        ? completedValue.round()
        : log?.durationMinutes,
    progress: progress,
    isCompleted: isCompleted,
    isPartial: !isCompleted && completedValue > 0,
    note: log?.note,
    loggedAt: log?.loggedAt,
    completedAt: log?.completedAt,
  );
}

DayReadingRecord _readingRecordFromLog(ReadingLog log) {
  final targetValue = log.targetValueSnapshot ?? log.targetValue;
  final unit = log.unitSnapshot ?? log.unit;
  final progress = _progress(log.completedValue, targetValue);
  final isCompleted =
      targetValue != null &&
      targetValue > 0 &&
      log.completedValue >= targetValue;

  return DayReadingRecord(
    trackerItemId: log.trackerItemId,
    title: log.itemTitleSnapshot ?? log.snapshotItemTitle ?? log.trackerItemId,
    categoryName: log.categoryNameSnapshot ?? log.snapshotItemCategoryName,
    iconKey: log.iconKeySnapshot ?? log.snapshotItemIconKey,
    colorToken: log.colorTokenSnapshot ?? log.snapshotItemColorToken,
    completedValue: log.completedValue,
    targetValue: targetValue,
    unit: unit,
    pagesRead: unit == ReadingUnit.pages.value
        ? log.completedValue.round()
        : null,
    minutesRead: unit == ReadingUnit.minutes.value
        ? log.completedValue.round()
        : log.durationMinutes,
    progress: progress,
    isCompleted: isCompleted,
    isPartial: !isCompleted && log.completedValue > 0,
    note: log.note,
    loggedAt: log.loggedAt,
    completedAt: log.completedAt,
  );
}
