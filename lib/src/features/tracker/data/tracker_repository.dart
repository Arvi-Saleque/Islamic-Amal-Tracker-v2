import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import 'log_snapshot_helper.dart';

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
