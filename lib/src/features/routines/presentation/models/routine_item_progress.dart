import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';

class RoutineItemProgress {
  const RoutineItemProgress({
    required this.item,
    required this.progress,
    required this.isComplete,
    this.completedCount,
    this.targetCount,
    this.unit,
    this.reflectionStatus,
    this.readingLog,
    this.gunahLog,
    this.sessionCounts,
    this.sessionValues,
  });

  final TrackerItem item;
  final double progress; // 0.0 to 1.0
  final bool isComplete;
  final double? completedCount;
  final double? targetCount;
  final String? unit;
  final String? reflectionStatus;
  final ReadingLog? readingLog;
  final GunahLog? gunahLog;
  final Map<String, int>? sessionCounts;
  final Map<String, double>? sessionValues;
}

class RoutineSlotSummary {
  const RoutineSlotSummary({
    required this.slot,
    required this.items,
    required this.completedCount,
    required this.totalCount,
    required this.progress,
  });

  final RoutineSlot slot;
  final List<RoutineItemProgress> items;
  final int completedCount;
  final int totalCount;
  final double progress; // 0.0 to 1.0
}
