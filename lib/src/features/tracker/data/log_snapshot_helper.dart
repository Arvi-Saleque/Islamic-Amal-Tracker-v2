import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';

class TrackerLogSnapshot {
  const TrackerLogSnapshot({
    required this.itemTitle,
    required this.categoryId,
    required this.categoryName,
    required this.iconKey,
    required this.colorToken,
    required this.trackerType,
    required this.targetValue,
    required this.unit,
    this.itemDescription,
    this.categoryIconKey,
    this.categoryColorToken,
    this.userId,
    this.routineSlot,
    this.isHabit = false,
  });

  /// A routine habit (`TrackerSection.habit`): ticked like an amal, but not
  /// part of the amal stats or smart events.
  final bool isHabit;

  final String? itemTitle;
  final String? itemDescription;
  final String? categoryId;
  final String? categoryName;
  final String? categoryIconKey;
  final String? categoryColorToken;
  final String? userId;
  final String? routineSlot;
  final String? iconKey;
  final String? colorToken;
  final String? trackerType;
  final double? targetValue;
  final String? unit;
}

Future<TrackerLogSnapshot> loadTrackerLogSnapshot(
  AppDatabase database,
  String trackerItemId, {
  required String expectedSection,
}) async {
  final item = await (database.select(
    database.trackerItems,
  )..where((item) => item.id.equals(trackerItemId))).getSingle();

  if (item.isArchived || item.deletedAt != null) {
    throw ArgumentError.value(
      trackerItemId,
      'trackerItemId',
      'Archived tracker item cannot accept log mutations.',
    );
  }

  // Habits are ticked like amal (daily_amal_logs, 2026-11-18).
  final habitAsAmal =
      expectedSection == TrackerSection.dailyAmal.value &&
      item.section == TrackerSection.habit.value;
  if (item.section != expectedSection && !habitAsAmal) {
    throw ArgumentError.value(
      trackerItemId,
      'trackerItemId',
      'Tracker item does not belong to the required tracker section.',
    );
  }

  final category =
      await (database.select(database.trackerCategories)
            ..where((category) => category.id.equals(item.categoryId)))
          .getSingleOrNull();

  return TrackerLogSnapshot(
    itemTitle: item.title,
    itemDescription: item.description,
    categoryId: item.categoryId,
    categoryName: category?.name,
    categoryIconKey: category?.iconKey,
    categoryColorToken: category?.colorToken,
    userId: item.userId,
    routineSlot: item.routineSlot,
    iconKey: item.iconKey,
    colorToken: item.colorToken,
    trackerType: item.trackerType,
    targetValue: item.targetValue,
    unit: item.unit,
    isHabit: habitAsAmal,
  );
}
