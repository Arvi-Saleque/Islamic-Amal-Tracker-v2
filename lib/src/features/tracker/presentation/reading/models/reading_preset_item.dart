import '../../../../../core/database/database_enums.dart';

class ReadingPresetItem {
  const ReadingPresetItem({
    required this.title,
    required this.categoryName,
    required this.targetValue,
    required this.unit,
    this.routineSlots = const [],
  });

  final String title;
  final String categoryName;
  final double targetValue;
  final String unit;

  /// The routine times the reading is put in (none: no time).
  final List<RoutineSlot> routineSlots;
}
