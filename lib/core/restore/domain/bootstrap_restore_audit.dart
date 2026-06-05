class BootstrapRestoreAudit {
  const BootstrapRestoreAudit({
    required this.pagesFetched,
    required this.tableStats,
    required this.dateStats,
    required this.orphanedDailyAmalLogs,
    required this.orphanedDhikrLogs,
    required this.orphanedReadingLogs,
    required this.orphanedPrayerLogs,
    required this.orphanedKazaLogs,
    required this.orphanedReflectionLogs,
    required this.p13SearchMatches,
  });

  final int pagesFetched;
  final Map<String, TableAuditStats> tableStats;
  final Map<String, DateAuditStats> dateStats;
  final int orphanedDailyAmalLogs;
  final int orphanedDhikrLogs;
  final int orphanedReadingLogs;
  final int orphanedPrayerLogs;
  final int orphanedKazaLogs;
  final int orphanedReflectionLogs;
  final List<SearchMatch> p13SearchMatches;
}

class TableAuditStats {
  const TableAuditStats({
    required this.fetchedFromCloud,
    required this.appliedToDrift,
    required this.failedToApply,
    required this.localTotalCount,
    required this.localActiveCount,
  });

  final int fetchedFromCloud;
  final int appliedToDrift;
  final int failedToApply;
  final int localTotalCount;
  final int localActiveCount; // deleted_at IS NULL
}

class DateAuditStats {
  const DateAuditStats({
    required this.minDate,
    required this.maxDate,
    required this.malformedDateCount,
    required this.todayCount,
  });

  final DateTime? minDate;
  final DateTime? maxDate;
  final int malformedDateCount; // null or weird dates
  final int todayCount; // rows matching today's local date
}

class SearchMatch {
  const SearchMatch({
    required this.tableName,
    required this.id,
    required this.matchText,
  });

  final String tableName;
  final String id;
  final String matchText;
}
