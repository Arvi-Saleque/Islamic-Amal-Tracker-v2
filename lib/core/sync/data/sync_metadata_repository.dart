import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/core/database/database_enums.dart';
import '../../../src/core/database/database_provider.dart';
import '../../../src/core/sync/sync_device_id_service.dart';
import '../../../src/core/sync/sync_metadata_dao.dart';

/// Riverpod provider for [SyncMetadataRepository].
final syncMetadataRepositoryProvider = Provider<SyncMetadataRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final dao = SyncMetadataDao(database);
  final deviceIdService = SyncDeviceIdService(dao);
  return SyncMetadataRepository(dao, deviceIdService);
});

/// Repository overseeing key-value identity metadata in local Drift database.
class SyncMetadataRepository {
  const SyncMetadataRepository(this._dao, this._deviceIdService);

  final SyncMetadataDao _dao;
  final SyncDeviceIdService _deviceIdService;

  /// Retrieves the currently authenticated user's local ID.
  Future<String?> getCurrentUserId() {
    return _dao.getValue(SyncMetadataKeys.currentUserId);
  }

  /// Sets the currently authenticated user's local ID.
  Future<void> setCurrentUserId(String? userId) {
    return _dao.setValue(SyncMetadataKeys.currentUserId, userId);
  }

  /// Retrieves the cloud account UUID attached to this device's local database.
  Future<String?> getAttachedCloudUserId() {
    return _dao.getValue('attached_cloud_user_id');
  }

  /// Sets the cloud account UUID attached to this device's local database.
  Future<void> setAttachedCloudUserId(String? userId) {
    return _dao.setValue('attached_cloud_user_id', userId);
  }

  /// Ensures that a stable, unique device ID exists in metadata (generates if missing).
  Future<String> ensureDeviceId() {
    return _deviceIdService.getOrCreateDeviceId();
  }

  /// Retrieves the device ID if it exists.
  Future<String?> getDeviceId() {
    return _deviceIdService.getExistingDeviceId();
  }

  Future<String?> getLastPullCursor() {
    return _dao.getValue(SyncMetadataKeys.lastPullCursor);
  }

  Future<void> setLastPullCursor(String cursor) {
    return _dao.setValue(SyncMetadataKeys.lastPullCursor, cursor);
  }

  Future<String?> getMetadataValue(String key) {
    return _dao.getValue(key);
  }

  Future<void> setMetadataValue(String key, String? value) {
    return _dao.setValue(key, value);
  }
}
