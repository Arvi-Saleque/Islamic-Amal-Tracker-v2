import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class SyncDeviceIdLocalStore {
  Future<String?> readDeviceId();

  Future<void> writeDeviceId(String deviceId);
}

class FileSyncDeviceIdLocalStore implements SyncDeviceIdLocalStore {
  const FileSyncDeviceIdLocalStore();

  /// The browser build has no files: the id lives in its local storage.
  static const _webKey = 'sync.device_id';

  @override
  Future<String?> readDeviceId() async {
    if (kIsWeb) {
      final value = (await SharedPreferences.getInstance()).getString(_webKey);
      return value == null || value.trim().isEmpty ? null : value.trim();
    }
    final file = await _deviceIdFile();
    if (!await file.exists()) return null;

    final value = (await file.readAsString()).trim();
    return value.isEmpty ? null : value;
  }

  @override
  Future<void> writeDeviceId(String deviceId) async {
    if (kIsWeb) {
      await (await SharedPreferences.getInstance()).setString(
        _webKey,
        deviceId,
      );
      return;
    }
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
