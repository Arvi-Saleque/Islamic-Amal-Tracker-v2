import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/routine_habit_filter.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../prayer_stats_rules.dart';
import '../coalesced_reload.dart';
import '../stats_models.dart';
import '../../../prayer/domain/prayer_gender.dart';

part 'day_amal_loader.dart';
part 'day_dhikr_loader.dart';
part 'day_kaza_loader.dart';
part 'day_prayer_loader.dart';
part 'day_progress_helpers.dart';
part 'day_reading_loader.dart';
part 'day_reflection_loader.dart';
part 'day_summary_calculator.dart';

class DayDetailRepository {
  const DayDetailRepository(AppDatabase database) : _database = database;

  final AppDatabase _database;

  Future<DayDetailReport> loadDay(DateTime date) async {
    final day = AppDateUtils.dateOnly(date);
    final prayers = await _loadPrayerRecords(_database, day);
    final amals = await _loadAmalRecords(_database, day);
    final dhikrs = await _loadDhikrRecords(_database, day);
    final readings = await _loadReadingRecords(_database, day);
    final reflections = await _loadReflectionRecords(_database, day);
    final kazaLogs = await _loadKazaRecords(_database, day);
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
      // Jumu'ah tracking and brother / sister change how prayers count.
      _database.appSettings,
    ]);

    return _watchDayUpdates(day, updates);
  }

  Stream<DayDetailReport> _watchDayUpdates(
    DateTime day,
    TableUpdateQuery updates,
  ) {
    return coalescedReloads(
      _database.tableUpdates(updates),
      () => loadDay(day),
    );
  }
}

/// The same day summary rule for days that come from elsewhere (a friend's
/// day in the Trusted Circle full access).
DayOverallSummary buildDayOverallSummary({
  required List<DayPrayerRecord> prayers,
  required List<DayAmalRecord> amals,
  required List<DayDhikrRecord> dhikrs,
  required List<DayReadingRecord> readings,
}) {
  return _buildOverallSummary(
    prayers: prayers,
    amals: amals,
    dhikrs: dhikrs,
    readings: readings,
    reflections: const [],
    kazaLogs: const [],
  );
}
