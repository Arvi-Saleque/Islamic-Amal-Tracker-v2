import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';

PrayerRepository buildTestPrayerRepository({
  required AppDatabase database,
  IdGenerator? idGenerator,
  SyncOutboxWriter? outboxWriter,
  SyncDeviceIdService? deviceIdService,
  DateTime Function()? nowProvider,
}) {
  return PrayerRepository(
    database: database,
    idGenerator: idGenerator ?? IdGenerator(),
    outboxWriter: outboxWriter ?? SyncOutboxWriter(SyncOutboxDao(database)),
    deviceIdService:
        deviceIdService ??
        SyncDeviceIdService(
          SyncMetadataDao(database),
          localStore: MemorySyncDeviceIdLocalStore(),
        ),
    nowProvider: nowProvider,
  );
}
