import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

abstract interface class SyncDeviceIdLocalStore {
  Future<String?> readDeviceId();

  Future<void> writeDeviceId(String deviceId);
}

class FileSyncDeviceIdLocalStore implements SyncDeviceIdLocalStore {
  const FileSyncDeviceIdLocalStore();

  @override
  Future<String?> readDeviceId() async {
    final file = await _deviceIdFile();
    if (!await file.exists()) return null;

    final value = (await file.readAsString()).trim();
    return value.isEmpty ? null : value;
  }

  @override
  Future<void> writeDeviceId(String deviceId) async {
    final file = await _deviceIdFile();
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    await file.writeAsString(deviceId, flush: true);
  }

  Future<File> _deviceIdFile() async {
    final dir = await getApplicationSupportDirectory();
    return File(p.join(dir.path, 'sync', 'device_id.txt'));
  }
}

class MemorySyncDeviceIdLocalStore implements SyncDeviceIdLocalStore {
  MemorySyncDeviceIdLocalStore([this.value]);

  String? value;

  @override
  Future<String?> readDeviceId() async => value;

  @override
  Future<void> writeDeviceId(String deviceId) async {
    value = deviceId;
  }
}
