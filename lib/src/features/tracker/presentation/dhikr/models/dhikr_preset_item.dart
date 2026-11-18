import '../../../../../core/database/database_enums.dart';

class DhikrPresetItem {
  const DhikrPresetItem({
    required this.title,
    required this.categoryName,
    required this.targetValue,
    required this.iconKey,
    this.routineSlots = const [],
  });

  final String title;
  final String categoryName;
  final double targetValue;
  final String iconKey;

  /// The routine times the dhikr is put in (none: no time).
  final List<RoutineSlot> routineSlots;
}
