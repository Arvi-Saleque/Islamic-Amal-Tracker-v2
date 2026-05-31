import 'package:uuid/uuid.dart';

import '../database/database_enums.dart';
import 'sync_metadata_dao.dart';

class SyncDeviceIdService {
  const SyncDeviceIdService(this._metadataDao);

  final SyncMetadataDao _metadataDao;

  Future<String> getOrCreateDeviceId() async {
    final existing = await getExistingDeviceId();
    if (existing != null) return existing;

    final deviceId = const Uuid().v4();
    await persistDeviceId(deviceId);
    return deviceId;
  }

  Future<String?> getExistingDeviceId() async {
    final value = await _metadataDao.getValue(SyncMetadataKeys.deviceId);
    if (value == null || value.trim().isEmpty) return null;
    return value;
  }

  Future<void> persistDeviceId(String deviceId) {
    if (!_uuidPattern.hasMatch(deviceId)) {
      throw ArgumentError.value(deviceId, 'deviceId', 'Must be a UUID.');
    }
    return _metadataDao.setValue(SyncMetadataKeys.deviceId, deviceId);
  }

  static final _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-'
    r'[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );
}

