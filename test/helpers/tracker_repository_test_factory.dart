import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

TrackerRepository buildTestTrackerRepository({
  required AppDatabase database,
  IdGenerator? idGenerator,
  SyncOutboxWriter? outboxWriter,
  SyncDeviceIdService? deviceIdService,
  bool requireAttachedUserForSync = false,
  DateTime Function()? nowProvider,
  bool enforceHistoricalEditWindow = false,
}) {
  final metadataDao = SyncMetadataDao(database);
  return TrackerRepository(
    database: database,
    idGenerator: idGenerator ?? IdGenerator(),
    outboxWriter: outboxWriter ?? SyncOutboxWriter(SyncOutboxDao(database)),
    deviceIdService:
        deviceIdService ??
        SyncDeviceIdService(
          metadataDao,
          localStore: MemorySyncDeviceIdLocalStore(),
        ),
    currentUserIdReader: requireAttachedUserForSync
        ? () => metadataDao.getValue(SyncMetadataKeys.currentUserId)
        : null,
    nowProvider: nowProvider,
    enforceHistoricalEditWindow: enforceHistoricalEditWindow,
  );
}
