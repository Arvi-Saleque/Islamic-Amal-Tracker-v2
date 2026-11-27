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
  // An item can have its daily reflection and any number of self-corrections
  // on the same day. The item's row shows the daily reflection (or, for an
  // item only used for corrections, its first correction); every other log
  // gets a row of its own. An item with nothing written that day is not a
  // row: each self-correction used to make an item of its own, and all of
  // them stood "not marked" every day after (2026-11).
  final dailyByItemId = <String, GunahLog>{};
  final correctionsByItemId = <String, List<GunahLog>>{};
  for (final log in logs) {
    if (log.reflectionType == 'self_correction') {
      correctionsByItemId.putIfAbsent(log.trackerItemId, () => []).add(log);
    } else {
      dailyByItemId[log.trackerItemId] = log;
    }
  }

  final shownLogIds = <String>{};
  final records = <DayReflectionRecord>[];
  for (final item in items) {
    final log =
        dailyByItemId[item.id] ?? correctionsByItemId[item.id]?.firstOrNull;
    if (log == null) continue;
    shownLogIds.add(log.id);
    records.add(
      _reflectionRecordFromItem(item, categories[item.categoryId], log),
    );
  }
  for (final log in logs) {
    if (shownLogIds.contains(log.id)) continue;
    final isOrphan = !items.any((item) => item.id == log.trackerItemId);
    if (isOrphan || log.reflectionType == 'self_correction') {
      records.add(_reflectionRecordFromLog(log));
    }
  }
  return records;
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
