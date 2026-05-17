import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';

part 'tracker_repository_categories.dart';
part 'tracker_repository_items.dart';
part 'tracker_repository_daily_amal.dart';
part 'tracker_repository_dhikr.dart';
part 'tracker_repository_reading.dart';
part 'tracker_repository_reflection.dart';
part 'tracker_repository_routines.dart';
part 'tracker_repository_dua_bridge.dart';
part 'tracker_repository_metadata.dart';

final trackerRepositoryProvider = Provider<TrackerRepository>((ref) {
  return TrackerRepository(
    database: ref.watch(appDatabaseProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
});

class TrackerRepository {
  TrackerRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
  }) : _database = database,
       _idGenerator = idGenerator;

  final AppDatabase _database;
  final IdGenerator _idGenerator;
}

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    return null;
  }
  return trimmed;
}

Value<T?> _snapshotValueIfMissing<T>(T? existingValue, T? snapshotValue) {
  if (existingValue != null) {
    return const Value.absent();
  }
  return Value(snapshotValue);
}

class AddDuaToDailyAmalResult {
  const AddDuaToDailyAmalResult({
    required this.trackerItemId,
    required this.wasCreated,
  });

  final String trackerItemId;
  final bool wasCreated;
}

class _TrackerLogSnapshot {
  const _TrackerLogSnapshot({
    required this.itemTitle,
    required this.itemDescription,
    required this.itemCategoryId,
    required this.itemCategoryName,
    required this.categoryIconKey,
    required this.categoryColorToken,
    required this.trackerType,
    required this.targetValue,
    required this.unit,
    required this.itemIconKey,
    required this.itemColorToken,
  });

  final String itemTitle;
  final String? itemDescription;
  final String itemCategoryId;
  final String? itemCategoryName;
  final String? categoryIconKey;
  final String? categoryColorToken;
  final String trackerType;
  final double? targetValue;
  final String? unit;
  final String itemIconKey;
  final String itemColorToken;
}

extension _TrackerRepositorySnapshotExtension on TrackerRepository {
  Future<_TrackerLogSnapshot> _snapshotForTrackerItem({
    required String trackerItemId,
    double? targetValue,
    String? unit,
  }) async {
    final item = await (_database.select(
      _database.trackerItems,
    )..where((item) => item.id.equals(trackerItemId))).getSingle();
    final category =
        await (_database.select(_database.trackerCategories)
              ..where((category) => category.id.equals(item.categoryId)))
            .getSingleOrNull();

    return _TrackerLogSnapshot(
      itemTitle: item.title,
      itemDescription: item.description,
      itemCategoryId: item.categoryId,
      itemCategoryName: category?.name,
      categoryIconKey: category?.iconKey,
      categoryColorToken: category?.colorToken,
      trackerType: item.trackerType,
      targetValue: targetValue ?? item.targetValue,
      unit: unit ?? item.unit,
      itemIconKey: item.iconKey,
      itemColorToken: item.colorToken,
    );
  }
}
