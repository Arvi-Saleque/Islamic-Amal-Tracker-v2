import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/utils/app_date_utils.dart';
import 'stats_models.dart';

class DayDetailRepository {
  const DayDetailRepository(AppDatabase database) : _database = database;

  final AppDatabase _database;

  Future<DayDetailReport> loadDay(DateTime date) async {
    final day = AppDateUtils.dateOnly(date);
    final prayers = await _loadPrayerRecords(day);
    final amals = await _loadAmalRecords(day);
    final dhikrs = await _loadDhikrRecords(day);
    final readings = await _loadReadingRecords(day);
    final reflections = await _loadReflectionRecords(day);
    final kazaLogs = await _loadKazaRecords(day);
    final summary = _buildOverallSummary(
      prayers: prayers,
      amals: amals,
      dhikrs: dhikrs,
      readings: readings,
      reflections: reflections,
      kazaLogs: kazaLogs,
    );

    return DayDetailReport(
      date: day,
      summary: summary,
      prayers: prayers,
      amals: amals,
      dhikrs: dhikrs,
      readings: readings,
      reflections: reflections,
      kazaLogs: kazaLogs,
    );
  }

  Stream<DayDetailReport> watchDay(DateTime date) {
    final day = AppDateUtils.dateOnly(date);
    final updates = TableUpdateQuery.onAllTables([
      _database.prayerLogs,
      _database.dailyAmalLogs,
      _database.dhikrLogs,
      _database.readingLogs,
      _database.gunahLogs,
      _database.kazaLogs,
      _database.kazaTrackers,
      _database.trackerItems,
      _database.trackerCategories,
      _database.prayerDefinitions,
    ]);

    return _watchDayUpdates(day, updates);
  }

  Stream<DayDetailReport> _watchDayUpdates(
    DateTime day,
    TableUpdateQuery updates,
  ) async* {
    yield await loadDay(day);
    await for (final _ in _database.tableUpdates(updates)) {
      yield await loadDay(day);
    }
  }

  Future<List<DayPrayerRecord>> _loadPrayerRecords(DateTime day) async {
    final definitions = await (_database.select(
      _database.prayerDefinitions,
    )..where((definition) => definition.isActive.equals(true))).get();
    final displayKeyByName = {
      for (final definition in definitions)
        definition.prayerName: definition.displayNameKey,
    };
    final logs =
        await (_database.select(_database.prayerLogs)
              ..where((log) => log.prayerDate.equals(day))
              ..orderBy([(log) => OrderingTerm.asc(log.prayerName)]))
            .get();

    return [
      for (final log in logs)
        DayPrayerRecord(
          prayerName: log.prayerName,
          displayNameKey: displayKeyByName[log.prayerName] ?? log.prayerName,
          fardStatus: log.fardStatus,
          punctualityStatus: log.punctualityStatus,
          jamaatStatus: log.jamaatStatus,
          sunnahBeforeStatus: log.sunnahBeforeStatus,
          sunnahAfterStatus: log.sunnahAfterStatus,
          witrStatus: log.witrStatus,
          isJumuah: log.isJumuah,
          jumuahStatus: log.jumuahStatus,
          note: log.note,
          loggedAt: log.loggedAt,
          completedAt: log.completedAt,
        ),
    ];
  }

  Future<List<DayAmalRecord>> _loadAmalRecords(DateTime day) async {
    final items = await _loadActiveItems(TrackerSection.dailyAmal);
    final categories = await _loadCategoriesById();
    final logs = await (_database.select(
      _database.dailyAmalLogs,
    )..where((log) => log.logDate.equals(day))).get();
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

  Future<List<DayDhikrRecord>> _loadDhikrRecords(DateTime day) async {
    final items = await _loadActiveItems(TrackerSection.dhikr);
    final categories = await _loadCategoriesById();
    final logs = await (_database.select(
      _database.dhikrLogs,
    )..where((log) => log.logDate.equals(day))).get();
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

  Future<List<DayReadingRecord>> _loadReadingRecords(DateTime day) async {
    final items = await _loadActiveItems(TrackerSection.reading);
    final categories = await _loadCategoriesById();
    final logs = await (_database.select(
      _database.readingLogs,
    )..where((log) => log.logDate.equals(day))).get();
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

  Future<List<DayReflectionRecord>> _loadReflectionRecords(DateTime day) async {
    final items = await _loadActiveItems(TrackerSection.gunah);
    final categories = await _loadCategoriesById();
    final logs = await (_database.select(
      _database.gunahLogs,
    )..where((log) => log.logDate.equals(day))).get();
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

  Future<List<DayKazaRecord>> _loadKazaRecords(DateTime day) async {
    final trackers = await _database.select(_database.kazaTrackers).get();
    final targetByPrayer = {
      for (final tracker in trackers) tracker.prayerName: tracker.dailyTarget,
    };
    final logs = await (_database.select(
      _database.kazaLogs,
    )..where((log) => log.logDate.equals(day))).get();

    return [
      for (final log in logs)
        DayKazaRecord(
          prayerName: log.prayerName,
          completedCount: log.count,
          targetCount: targetByPrayer[log.prayerName],
          note: log.note,
          loggedAt: log.loggedAt,
        ),
    ];
  }

  Future<List<TrackerItem>> _loadActiveItems(TrackerSection section) {
    return (_database.select(_database.trackerItems)
          ..where(
            (item) =>
                item.section.equals(section.value) &
                item.isArchived.equals(false),
          )
          ..orderBy([(item) => OrderingTerm.asc(item.sortOrder)]))
        .get();
  }

  Future<Map<String, TrackerCategory>> _loadCategoriesById() async {
    final categories = await _database
        .select(_database.trackerCategories)
        .get();
    return {for (final category in categories) category.id: category};
  }
}

DayOverallSummary _buildOverallSummary({
  required List<DayPrayerRecord> prayers,
  required List<DayAmalRecord> amals,
  required List<DayDhikrRecord> dhikrs,
  required List<DayReadingRecord> readings,
  required List<DayReflectionRecord> reflections,
  required List<DayKazaRecord> kazaLogs,
}) {
  final prayerCompleted = prayers.where(_isPrayerCompleted).length;
  final amalCompleted = amals.where((record) => record.isCompleted).length;
  final dhikrCompleted = dhikrs.where((record) => record.isCompleted).length;
  final readingCompleted = readings
      .where((record) => record.isCompleted)
      .length;
  final reflectionPositive = reflections
      .where((record) => record.isPositive)
      .length;
  final kazaCompleted = kazaLogs.fold<int>(
    0,
    (sum, record) => sum + record.completedCount,
  );
  final completed =
      prayerCompleted +
      amalCompleted +
      dhikrCompleted +
      readingCompleted +
      reflectionPositive +
      kazaCompleted;
  final target =
      prayers.length +
      amals.length +
      dhikrs.length +
      readings.length +
      reflections.length;
  final partial =
      amals.where((record) => record.isPartial).length +
      dhikrs.where((record) => record.isPartial).length +
      readings.where((record) => record.isPartial).length;
  final missed = prayers.where(_isPrayerMissed).length;
  final notMarked =
      prayers.where(_isPrayerNotMarked).length +
      amals.where((record) => !record.isCompleted && !record.isPartial).length +
      dhikrs
          .where((record) => !record.isCompleted && !record.isPartial)
          .length +
      readings
          .where((record) => !record.isCompleted && !record.isPartial)
          .length +
      reflections
          .where((record) => record.status == GunahStatus.notMarked.value)
          .length;
  final progress = target <= 0 ? 0.0 : (completed / target).clamp(0.0, 1.0);

  return DayOverallSummary(
    overallProgress: progress,
    completedCount: completed,
    targetCount: target,
    partialCount: partial,
    missedCount: missed,
    notMarkedCount: notMarked,
    statusCode: _statusCode(progress, target, partial, missed),
  );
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
  final isCompleted =
      targetCount != null && targetCount > 0 && completedCount >= targetCount;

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
  final isCompleted =
      log.targetCount != null &&
      log.targetCount! > 0 &&
      log.completedCount >= log.targetCount!;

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
    isPrivate: log?.isPrivate ?? true,
    note: log?.note,
    loggedAt: log?.loggedAt,
    completedAt: log?.completedAt,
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
  );
}

bool _isPrayerCompleted(DayPrayerRecord record) {
  if (record.isJumuah) {
    return record.jumuahStatus == JumuahStatus.prayedJumuah.value ||
        record.jumuahStatus == JumuahStatus.prayedDhuhrInstead.value ||
        record.jumuahStatus == JumuahStatus.excused.value;
  }
  return record.fardStatus == FardStatus.prayed.value ||
      record.fardStatus == FardStatus.kaza.value ||
      record.fardStatus == FardStatus.excused.value;
}

bool _isPrayerMissed(DayPrayerRecord record) {
  return record.isJumuah
      ? record.jumuahStatus == JumuahStatus.missed.value
      : record.fardStatus == FardStatus.missed.value;
}

bool _isPrayerNotMarked(DayPrayerRecord record) {
  return record.isJumuah
      ? record.jumuahStatus == JumuahStatus.notMarked.value
      : record.fardStatus == FardStatus.notMarked.value;
}

bool _isPositiveReflectionStatus(String status) {
  return status == GunahStatus.cleanDay.value ||
      status == GunahStatus.resisted.value ||
      status == GunahStatus.repented.value ||
      status == 'overcome' ||
      status == 'overcame' ||
      status == 'is_overcome';
}

double _progress(double completed, double? target) {
  if (target == null || target <= 0) return completed > 0 ? 1.0 : 0.0;
  return (completed / target).clamp(0.0, 1.0);
}

String _statusCode(double progress, int target, int partial, int missed) {
  if (target == 0) return 'empty';
  if (progress >= 1) return 'completed';
  if (missed > 0) return 'missed';
  if (partial > 0 || progress > 0) return 'partial';
  return 'not_marked';
}
