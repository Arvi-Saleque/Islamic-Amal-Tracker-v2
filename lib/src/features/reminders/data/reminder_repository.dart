import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/sync/sync_device_id_service.dart';
import '../../../core/sync/sync_metadata_dao.dart';
import '../../../core/sync/sync_outbox_dao.dart';
import '../../../core/sync/sync_outbox_writer.dart';
import '../../../core/sync/sync_repository_transaction.dart';
import '../../../core/sync/sync_write_identity.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../../tracker/data/tracker_repository.dart';
import 'reminder_schedule_snapshot.dart';
import 'sync/reminder_sync_mapper.dart';

part 'reminder_repository_queries.dart';
part 'reminder_repository_save_fixed_time.dart';
part 'reminder_repository_save_prayer_relative.dart';
part 'reminder_repository_disable.dart';
part 'reminder_repository_tracker_flags.dart';
part 'reminder_repository_target_key.dart';
part 'reminder_repository_core_repair.dart';
part 'reminder_repository_core_defaults.dart';
part 'reminder_repository_schedule.dart';

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final metadataDao = SyncMetadataDao(database);
  return ReminderRepository(
    database: database,
    idGenerator: ref.watch(idGeneratorProvider),
    trackerRepository: ref.watch(trackerRepositoryProvider),
    outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
    deviceIdService: SyncDeviceIdService(SyncMetadataDao(database)),
    currentUserIdReader: () =>
        metadataDao.getValue(SyncMetadataKeys.currentUserId),
  );
});

class ReminderRepository {
  ReminderRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
    required TrackerRepository trackerRepository,
    SyncOutboxWriter? outboxWriter,
    SyncDeviceIdService? deviceIdService,
    Future<String?> Function()? currentUserIdReader,
  }) : _database = database,
       _idGenerator = idGenerator,
       _trackerRepository = trackerRepository,
       _outboxWriter =
           outboxWriter ?? SyncOutboxWriter(SyncOutboxDao(database)),
       _deviceIdService =
           deviceIdService ?? SyncDeviceIdService(SyncMetadataDao(database)),
       _currentUserIdReader = currentUserIdReader ?? _noCurrentUserId,
       _requiresAttachedUserForSync = currentUserIdReader != null,
       _syncTransaction = SyncRepositoryTransaction(database);

  final AppDatabase _database;
  final IdGenerator _idGenerator;
  final TrackerRepository _trackerRepository;
  final SyncOutboxWriter _outboxWriter;
  final SyncDeviceIdService _deviceIdService;
  final Future<String?> Function() _currentUserIdReader;
  final bool _requiresAttachedUserForSync;
  final SyncRepositoryTransaction _syncTransaction;
  static const _syncMapper = ReminderSyncMapper();

  Future<bool> hasRemoteReminderRules() async {
    final count =
        await (_database.select(_database.reminderRules)..where(
              (rule) => rule.syncStatus.equals(SyncRecordStatuses.synced),
            ))
            .get();
    return count.isNotEmpty;
  }

  Future<ReminderRule?> _getReminderRule(String id) {
    return (_database.select(
      _database.reminderRules,
    )..where((rule) => rule.id.equals(id))).getSingleOrNull();
  }

  Future<SyncWriteIdentity> _syncIdentity({
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) {
    return resolveSyncWriteIdentity(
      currentUserIdReader: _currentUserIdReader,
      requiresAttachedUserForSync: _requiresAttachedUserForSync,
      deviceIdService: _deviceIdService,
      intent: intent,
    );
  }

  Future<void> _enqueueReminderRuleUpsert(
    ReminderRule rule, {
    required int baseVersion,
  }) async {
    String? categoryRemoteId;
    if (rule.categoryId != null) {
      final category = await (_database.select(
        _database.reminderCategories,
      )..where((cat) => cat.id.equals(rule.categoryId!))).getSingleOrNull();
      categoryRemoteId = category?.remoteId;
    }

    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.reminderRules,
      recordRemoteId: rule.remoteId,
      payloadJson: _syncMapper.ruleToPayload(
        rule,
        categoryRemoteId: categoryRemoteId,
      ),
      baseVersion: baseVersion,
    );
  }

  Future<void> _enqueueReminderRuleDelete(
    ReminderRule rule, {
    required int baseVersion,
  }) async {
    String? categoryRemoteId;
    if (rule.categoryId != null) {
      final category = await (_database.select(
        _database.reminderCategories,
      )..where((cat) => cat.id.equals(rule.categoryId!))).getSingleOrNull();
      categoryRemoteId = category?.remoteId;
    }

    return _outboxWriter.enqueueDelete(
      tableName: SyncTableNames.reminderRules,
      recordRemoteId: rule.remoteId,
      payloadJson: _syncMapper.ruleToPayload(
        rule,
        categoryRemoteId: categoryRemoteId,
      ),
      baseVersion: baseVersion,
    );
  }

  Future<void> _softDeleteDuplicateReminderRules({
    required String keepRuleId,
    required List<ReminderRule> duplicateRules,
    required DateTime now,
    required String? deviceId,
    required SyncWriteIdentity syncIdentity,
  }) async {
    for (final duplicate in duplicateRules) {
      if (duplicate.id == keepRuleId || duplicate.deletedAt != null) continue;

      final deleted = duplicate.copyWith(
        isEnabled: false,
        userId: Value(duplicate.userId ?? syncIdentity.userId),
        syncStatus: syncIdentity.shouldEnqueueSync
            ? SyncRecordStatuses.pending
            : SyncRecordStatuses.localOnly,
        updatedAt: now,
        deletedAt: Value(now),
        version: duplicate.version + 1,
        sourceDeviceId: Value(deviceId),
      );

      await _database
          .into(_database.reminderRules)
          .insertOnConflictUpdate(deleted);
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueReminderRuleDelete(
          deleted,
          baseVersion: _baseVersionForLocalReminderRule(duplicate),
        );
      }
    }
  }
}

Future<String?> _noCurrentUserId() async => null;

int _baseVersionForLocalReminderRule(ReminderRule row) {
  if (row.syncStatus == SyncRecordStatuses.localOnly) {
    return 0;
  }
  return row.version;
}

class ReminderCoreDefinition {
  const ReminderCoreDefinition({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.title,
    required this.titleKey,
    required this.scheduleType,
    this.prayerName,
    this.offsetMinutes,
    this.fixedTimeMinutes,
    this.hour,
    this.minute,
    required this.deliveryMode,
  });

  final String id;
  final String targetType;
  final String targetId;
  final String title;
  final String titleKey;
  final String scheduleType;
  final String? prayerName;
  final int? offsetMinutes;
  final int? fixedTimeMinutes;
  final int? hour;
  final int? minute;
  final String deliveryMode;
}

List<int> decodeReminderDaysOfWeek(String? value) {
  if (value == null || value.trim().isEmpty) {
    return const <int>[];
  }

  return value
      .split(',')
      .map(int.tryParse)
      .whereType<int>()
      .where((day) => day >= DateTime.monday && day <= DateTime.sunday)
      .toList(growable: false);
}
