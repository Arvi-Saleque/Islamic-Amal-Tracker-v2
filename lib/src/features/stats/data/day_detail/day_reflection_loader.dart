part of 'day_detail_repository.dart';

Future<List<DayReflectionRecord>> _loadReflectionRecords(
  AppDatabase database,
  DateTime day,
) async {
  final items = await _loadActiveItems(database, TrackerSection.gunah, day);
  final categories = await _loadCategoriesById(database);
  final logs =
      await (database.select(database.gunahLogs)..where(
            (log) => log.logDate.equalsValue(day) & log.deletedAt.isNull(),
          ))
          .get();
  final logsByItemId = {for (final log in logs) log.trackerItemId: log};

  return [
    for (final item in items)
      _reflectionRecordFromItem(
        item,
        categories[item.categoryId],
        logsByItemId[item.id],
      ),
    for (final log in logs)
      if (!items.any((item) => item.id == log.trackerItemId))
        _reflectionRecordFromLog(log),
  ];
}

DayReflectionRecord _reflectionRecordFromItem(
  TrackerItem item,
  TrackerCategory? category,
  GunahLog? log,
) {
  final status = log?.status ?? GunahStatus.notMarked.value;

  return DayReflectionRecord(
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
    status: status,
    intensity: null,
    resistanceCount: log?.resistanceCount,
    isPositive: _isPositiveReflectionStatus(status),
    isPrivate: log?.isPrivate ?? false,
    note: log?.note,
    loggedAt: log?.loggedAt,
    completedAt: log?.completedAt,
    reflectionType: log?.reflectionType ?? 'daily_reflection',
    correctionStatus: log?.correctionStatus,
  );
}

DayReflectionRecord _reflectionRecordFromLog(GunahLog log) {
  return DayReflectionRecord(
    trackerItemId: log.trackerItemId,
    title: log.itemTitleSnapshot ?? log.snapshotItemTitle ?? log.trackerItemId,
    categoryName: log.categoryNameSnapshot ?? log.snapshotItemCategoryName,
    iconKey: log.iconKeySnapshot ?? log.snapshotItemIconKey,
    colorToken: log.colorTokenSnapshot ?? log.snapshotItemColorToken,
    status: log.status,
    intensity: null,
    resistanceCount: log.resistanceCount,
    isPositive: _isPositiveReflectionStatus(log.status),
    isPrivate: log.isPrivate,
    note: log.note,
    loggedAt: log.loggedAt,
    completedAt: log.completedAt,
    reflectionType: log.reflectionType,
    correctionStatus: log.correctionStatus,
  );
}

bool _isPositiveReflectionStatus(String status) {
  return status == GunahStatus.cleanDay.value ||
      status == GunahStatus.resisted.value ||
      status == GunahStatus.repented.value ||
      status == 'overcome' ||
      status == 'overcame' ||
      status == 'is_overcome';
}
