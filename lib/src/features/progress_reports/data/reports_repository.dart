import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';

part 'reports_models.dart';
part 'reports_query_helpers.dart';
part 'reports_progress_helpers.dart';
part 'reports_daily_loader.dart';
part 'reports_period_loader.dart';
part 'reports_streak_loader.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository(database: ref.watch(appDatabaseProvider));
});

abstract class _ReportsRepositoryBase {
  AppDatabase get _database;
}

class ReportsRepository extends _ReportsRepositoryBase
    with
        _QueryHelpersMixin,
        _DailyReportMixin,
        _PeriodReportMixin,
        _StreakReportMixin {
  ReportsRepository({required AppDatabase database}) : _database = database;

  @override
  final AppDatabase _database;

  Future<ReportsSummary> loadSummary(DateTime anchorDate) async {
    final today = AppDateUtils.dateOnly(anchorDate);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final monthStart = DateTime(today.year, today.month);
    final monthEnd = DateTime(today.year, today.month + 1, 0);

    final daily = await _loadDay(today);
    final week = await _loadPeriod(weekStart, today);
    final month = await _loadPeriod(monthStart, monthEnd);
    final streak = await _loadStreak(today);

    return ReportsSummary(
      anchorDate: today,
      daily: daily,
      week: week,
      month: month,
      streak: streak,
    );
  }
}
