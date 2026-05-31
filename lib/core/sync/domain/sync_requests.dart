import 'sync_enums.dart';

final class PushSyncRequest {
  PushSyncRequest({
    required this.userId,
    required this.deviceId,
    required List<SyncOperationEnvelope> operations,
    required this.schemaVersion,
  }) : operations = List<SyncOperationEnvelope>.unmodifiable(operations);

  final String userId;
  final String deviceId;
  final List<SyncOperationEnvelope> operations;
  final int schemaVersion;
}

final class PullSyncRequest {
  const PullSyncRequest({
    required this.userId,
    required this.deviceId,
    required this.sinceCursor,
    required this.schemaVersion,
  });

  final String userId;
  final String deviceId;
  final String? sinceCursor;
  final int schemaVersion;
}

final class BootstrapRestoreRequest {
  const BootstrapRestoreRequest({
    required this.userId,
    required this.deviceId,
    required this.schemaVersion,
  });

  final String userId;
  final String deviceId;
  final int schemaVersion;
}

final class SyncOperationEnvelope {
  SyncOperationEnvelope({
    required this.operationId,
    required this.tableName,
    required this.recordRemoteId,
    required this.operationType,
    required Map<String, dynamic> payload,
    required this.baseVersion,
    required this.createdAt,
  }) : payload = Map<String, dynamic>.unmodifiable(payload);

  final String operationId;
  final String tableName;
  final String recordRemoteId;
  final SyncOperationType operationType;
  final Map<String, dynamic> payload;
  final int? baseVersion;
  final DateTime createdAt;
}
