import 'sync_enums.dart';

final class PushSyncResponse {
  PushSyncResponse({
    required List<String> acceptedOperationIds,
    required List<SyncConflictEnvelope> conflicts,
    required List<SyncRejectedOperation> rejected,
    required this.serverCursor,
  }) : acceptedOperationIds = List<String>.unmodifiable(acceptedOperationIds),
       conflicts = List<SyncConflictEnvelope>.unmodifiable(conflicts),
       rejected = List<SyncRejectedOperation>.unmodifiable(rejected);

  final List<String> acceptedOperationIds;
  final List<SyncConflictEnvelope> conflicts;
  final List<SyncRejectedOperation> rejected;
  final String? serverCursor;
}

final class PullSyncResponse {
  PullSyncResponse({
    required this.serverCursor,
    required List<RemoteChangeEnvelope> changes,
  }) : changes = List<RemoteChangeEnvelope>.unmodifiable(changes);

  final String serverCursor;
  final List<RemoteChangeEnvelope> changes;
}

final class BootstrapRestoreResponse {
  BootstrapRestoreResponse({
    required this.serverCursor,
    required Map<String, List<Map<String, dynamic>>> tables,
  }) : tables = _immutableTables(tables);

  final String serverCursor;
  final Map<String, List<Map<String, dynamic>>> tables;
}

final class RemoteChangeEnvelope {
  RemoteChangeEnvelope({
    required this.tableName,
    required this.recordRemoteId,
    required this.operationType,
    required Map<String, dynamic> payload,
    required this.version,
    required this.updatedAt,
    required this.deletedAt,
    required this.sourceDeviceId,
  }) : payload = Map<String, dynamic>.unmodifiable(payload);

  final String tableName;
  final String recordRemoteId;
  final SyncOperationType operationType;
  final Map<String, dynamic> payload;
  final int version;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String? sourceDeviceId;
}

final class SyncConflictEnvelope {
  SyncConflictEnvelope({
    required this.operationId,
    required this.tableName,
    required this.recordRemoteId,
    required Map<String, dynamic> localPayload,
    required Map<String, dynamic> serverPayload,
    required this.serverVersion,
  }) : localPayload = Map<String, dynamic>.unmodifiable(localPayload),
       serverPayload = Map<String, dynamic>.unmodifiable(serverPayload);

  final String operationId;
  final String tableName;
  final String recordRemoteId;
  final Map<String, dynamic> localPayload;
  final Map<String, dynamic> serverPayload;
  final int serverVersion;
}

final class SyncRejectedOperation {
  const SyncRejectedOperation({
    required this.operationId,
    required this.reasonCode,
    required this.message,
  });

  final String operationId;
  final String reasonCode;
  final String message;
}

Map<String, List<Map<String, dynamic>>> _immutableTables(
  Map<String, List<Map<String, dynamic>>> tables,
) {
  final immutableTables = <String, List<Map<String, dynamic>>>{};

  for (final entry in tables.entries) {
    immutableTables[entry.key] = List<Map<String, dynamic>>.unmodifiable(
      entry.value.map((row) => Map<String, dynamic>.unmodifiable(row)),
    );
  }

  return Map<String, List<Map<String, dynamic>>>.unmodifiable(immutableTables);
}
