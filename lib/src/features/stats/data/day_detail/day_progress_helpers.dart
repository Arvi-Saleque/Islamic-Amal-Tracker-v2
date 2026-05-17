part of 'day_detail_repository.dart';

Future<List<TrackerItem>> _loadActiveItems(
  AppDatabase database,
  TrackerSection section,
  DateTime day,
) {
  final start = AppDateUtils.dateOnly(day);
  final end = start.add(const Duration(days: 1));

  return (database.select(database.trackerItems)
        ..where(
          (item) =>
              item.section.equals(section.value) &
              item.createdAt.isSmallerOrEqualValue(end) &
              (item.deletedAt.isNull() |
                  item.deletedAt.isBiggerThanValue(start)),
        )
        ..orderBy([(item) => OrderingTerm.asc(item.sortOrder)]))
      .get();
}

Future<Map<String, TrackerCategory>> _loadCategoriesById(
  AppDatabase database,
) async {
  final categories = await database.select(database.trackerCategories).get();
  return {for (final category in categories) category.id: category};
}

double _progress(double completed, double? target) {
  if (target == null || target <= 0) return completed > 0 ? 1.0 : 0.0;
  return (completed / target).clamp(0.0, 1.0);
}
