import '../database/database_enums.dart';
import 'sync_device_id_service.dart';

enum SyncWriteIntent { userEdit, systemGenerated }

class SyncWriteIdentity {
  const SyncWriteIdentity({
    required this.userId,
    required this.deviceId,
    required this.shouldEnqueueSync,
  });

  final String? userId;
  final String? deviceId;
  final bool shouldEnqueueSync;

  String get syncStatus => shouldEnqueueSync
      ? SyncRecordStatuses.pending
      : SyncRecordStatuses.localOnly;
}

Future<SyncWriteIdentity> resolveSyncWriteIdentity({
  required Future<String?> Function() currentUserIdReader,
  required bool requiresAttachedUserForSync,
  required SyncDeviceIdService deviceIdService,
  SyncWriteIntent intent = SyncWriteIntent.userEdit,
}) async {
  final userId = _blankToNull(await currentUserIdReader());
  final hasAttachedUser = userId != null;

  if (!requiresAttachedUserForSync || hasAttachedUser) {
    return SyncWriteIdentity(
      userId: userId,
      deviceId: await deviceIdService.getOrCreateDeviceId(),
      shouldEnqueueSync: true,
    );
  }

  final deviceId = intent == SyncWriteIntent.userEdit
      ? await deviceIdService.getOrCreateDeviceId()
      : null;

  return SyncWriteIdentity(
    userId: null,
    deviceId: deviceId,
    shouldEnqueueSync: false,
  );
}

int baseVersionForLocalOnlyRow({
  required String syncStatus,
  required int version,
}) {
  if (syncStatus == SyncRecordStatuses.localOnly) return 0;
  return version;
}

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}
