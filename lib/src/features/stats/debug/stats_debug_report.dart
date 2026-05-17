import '../../../core/database/app_database.dart';
import '../../../core/utils/app_date_utils.dart';
import '../data/day_detail_repository.dart';
import '../data/stats_models.dart';

Future<String> buildStatsDebugReport(
  AppDatabase database,
  DateTime date,
) async {
  final report = await DayDetailRepository(database).loadDay(date);
  final buffer = StringBuffer()
    ..writeln('Date: ${_formatDate(AppDateUtils.dateOnly(report.date))}')
    ..writeln()
    ..writeln('Overall:')
    ..writeln('- progress: ${report.summary.formattedProgressLabel}')
    ..writeln('- completed count: ${report.summary.completedCount}')
    ..writeln('- target count: ${report.summary.targetCount}')
    ..writeln('- partial count: ${report.summary.partialCount}')
    ..writeln('- missed count: ${report.summary.missedCount}')
    ..writeln('- not marked count: ${report.summary.notMarkedCount}')
    ..writeln();

  _writeSection(
    buffer,
    title: 'Prayer',
    lines: report.prayers.map(_formatPrayerRecord),
  );
  _writeSection(
    buffer,
    title: 'Daily Amal',
    lines: report.amals.map(_formatAmalRecord),
  );
  _writeSection(
    buffer,
    title: 'Dhikr',
    lines: report.dhikrs.map(_formatDhikrRecord),
  );
  _writeSection(
    buffer,
    title: 'Reading',
    lines: report.readings.map(_formatReadingRecord),
  );
  _writeSection(
    buffer,
    title: 'Reflection',
    lines: report.reflections.map(_formatReflectionRecord),
  );
  _writeSection(
    buffer,
    title: 'Kaza',
    lines: report.kazaLogs.map(_formatKazaRecord),
    trailingBlankLine: false,
  );

  return buffer.toString();
}

void _writeSection(
  StringBuffer buffer, {
  required String title,
  required Iterable<String> lines,
  bool trailingBlankLine = true,
}) {
  buffer.writeln('$title:');
  final lineList = lines.toList();
  if (lineList.isEmpty) {
    buffer.writeln('- empty');
  } else {
    for (final line in lineList) {
      buffer.writeln('- $line');
    }
  }
  if (trailingBlankLine) buffer.writeln();
}

String _formatPrayerRecord(DayPrayerRecord record) {
  final prayerName = _displayName(record.prayerName);
  if (record.isJumuah && record.jumuahStatus != null) {
    return '$prayerName: ${record.jumuahStatus}';
  }
  if (record.fardStatus == 'not_marked') {
    return '$prayerName: ${record.fardStatus}';
  }

  final statuses = [
    record.fardStatus,
    if (record.punctualityStatus != 'not_applicable') record.punctualityStatus,
    if (record.jamaatStatus != 'not_applicable') record.jamaatStatus,
  ];
  return '$prayerName: ${statuses.join(', ')}';
}

String _formatAmalRecord(DayAmalRecord record) {
  final target = record.targetValue ?? 1;
  final status = record.isCompleted
      ? 'completed'
      : record.isPartial
      ? 'partial'
      : 'not completed';
  return '${record.title}: ${_formatNumber(record.completedValue)} / '
      '${_formatNumber(target)} $status';
}

String _formatDhikrRecord(DayDhikrRecord record) {
  final target = record.targetCount ?? 0;
  final status = record.isCompleted
      ? 'completed'
      : record.isPartial
      ? 'partial'
      : 'not completed';
  return '${record.title}: ${record.completedCount} / $target $status';
}

String _formatReadingRecord(DayReadingRecord record) {
  final target = record.targetValue ?? 0;
  final status = record.isCompleted
      ? 'completed'
      : record.isPartial
      ? 'partial'
      : 'not completed';
  final unit = record.unit == null ? '' : ' ${record.unit}';
  return '${record.title}: ${_formatNumber(record.completedValue)} / '
      '${_formatNumber(target)}$unit $status';
}

String _formatReflectionRecord(DayReflectionRecord record) {
  return '${record.title}: ${record.status}';
}

String _formatKazaRecord(DayKazaRecord record) {
  final status = record.completedCount > 0 ? 'completed' : 'not completed';
  final targetSuffix = record.targetCount == null
      ? ''
      : ' / ${record.targetCount}';
  return '${_displayName(record.prayerName)}: '
      '${record.completedCount}$targetSuffix $status';
}

String _formatDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String _formatNumber(num value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}

String _displayName(String value) {
  return value
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}
