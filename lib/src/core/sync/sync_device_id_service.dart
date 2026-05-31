import 'package:uuid/uuid.dart';

import '../database/database_enums.dart';
import 'sync_device_id_local_store.dart';
import 'sync_metadata_dao.dart';

class SyncDeviceIdService {
  const SyncDeviceIdService(
    this._metadataDao, {
    SyncDeviceIdLocalStore localStore = const FileSyncDeviceIdLocalStore(),
  }) : _localStore = localStore;

  final SyncMetadataDao _metadataDao;
  final SyncDeviceIdLocalStore _localStore;

  Future<String> getOrCreateDeviceId() async {
    final existing = await getExistingDeviceId();
    if (existing != null) return existing;

    final deviceId = const Uuid().v4();
    await persistDeviceId(deviceId);
    return deviceId;
  }

  Future<String?> getExistingDeviceId() async {
    final metadataValue = _normalizeDeviceId(
      await _metadataDao.getValue(SyncMetadataKeys.deviceId),
    );
    if (metadataValue != null) {
      await _mirrorLocalStoreIfMissing(metadataValue);
      return metadataValue;
    }

    final localValue = _normalizeDeviceId(await _localStore.readDeviceId());
    if (localValue != null) {
      await _metadataDao.setValue(SyncMetadataKeys.deviceId, localValue);
      return localValue;
    }

    return null;
  }

  Future<void> persistDeviceId(String deviceId) async {
    final normalized = _normalizeDeviceId(deviceId);
    if (normalized == null) {
      throw ArgumentError.value(deviceId, 'deviceId', 'Must be a UUID.');
    }

    await _metadataDao.setValue(SyncMetadataKeys.deviceId, normalized);
    await _localStore.writeDeviceId(normalized);
  }

  Future<void> _mirrorLocalStoreIfMissing(String deviceId) async {
    final localValue = _normalizeDeviceId(await _localStore.readDeviceId());
    if (localValue != deviceId) {
      await _localStore.writeDeviceId(deviceId);
    }
  }

  static String? _normalizeDeviceId(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return _uuidPattern.hasMatch(trimmed) ? trimmed : null;
  }

  static final _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-'
    r'[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );
}
