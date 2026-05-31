import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../../smart/data/smart_event_types.dart';
import 'log_snapshot_helper.dart';
import 'tracker_action_event_repository.dart';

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
    actionEventRepository: ref.watch(trackerActionEventRepositoryProvider),
  );
});

class TrackerRepository {
  TrackerRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
    TrackerActionEventRepository? actionEventRepository,
  }) : _database = database,
       _idGenerator = idGenerator,
       _actionEventRepository =
           actionEventRepository ??
           TrackerActionEventRepository(
             database: database,
             idGenerator: idGenerator,
           );

  final AppDatabase _database;
  final IdGenerator _idGenerator;
  final TrackerActionEventRepository _actionEventRepository;

  Future<void> _recordTrackerAction({
    required TrackerLogSnapshot snapshot,
    required SmartItemType itemType,
    required String trackerItemId,
    required SmartActionType actionType,
    required SmartEventSource source,
    required DateTime actionAt,
    double? valueDelta,
    double? valueBefore,
    double? valueAfter,
    String? metadataJson,
  }) {
    return _actionEventRepository.recordAction(
      userId: snapshot.userId,
      itemType: itemType,
      itemId: trackerItemId,
      actionType: actionType,
      actionAt: actionAt,
      routineSlot: _smartRoutineSlotFromValue(snapshot.routineSlot),
      valueDelta: valueDelta,
      valueBefore: valueBefore,
      valueAfter: valueAfter,
      source: source,
      metadataJson: metadataJson,
    );
  }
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

SmartRoutineSlot? _smartRoutineSlotFromValue(String? value) {
  for (final slot in SmartRoutineSlot.values) {
    if (slot.value == value) return slot;
  }
  return null;
}

class AddDuaToDailyAmalResult {
  const AddDuaToDailyAmalResult({
    required this.trackerItemId,
    required this.wasCreated,
  });

  final String trackerItemId;
  final bool wasCreated;
}
