import 'dart:convert';

import 'item_metadata_sync.dart';
import 'phase6_sync_tables.dart';
import 'sync_enums.dart';
import 'sync_local_delta.dart';

final class PendingSyncOperation {
  PendingSyncOperation({
    required this.operationId,
    required this.tableName,
    required this.recordRemoteId,
    required this.operationType,
    required this.baseVersion,
    required this.payloadJson,
    required this.createdAt,
  }) {
    Phase6SyncTables.requireAllowed(tableName);
    if (operationId.trim().isEmpty) {
      throw ArgumentError.value(
        operationId,
        'operationId',
        'Must not be empty.',
      );
    }
    if (recordRemoteId.trim().isEmpty) {
      throw ArgumentError.value(
        recordRemoteId,
        'recordRemoteId',
        'Must not be empty.',
      );
    }
    if (payloadJson.trim().isEmpty) {
      throw ArgumentError.value(
        payloadJson,
        'payloadJson',
        'Must not be empty.',
      );
    }
  }

  factory PendingSyncOperation.fromJson(Map<String, dynamic> json) {
    _expectKeys(json, const {
      'operationId',
      'tableName',
      'recordRemoteId',
      'operationType',
      'baseVersion',
      'payloadJson',
      'createdAt',
    }, 'PendingSyncOperation');

    return PendingSyncOperation(
      operationId: _readString(json, 'operationId'),
      tableName: _readString(json, 'tableName'),
      recordRemoteId: _readString(json, 'recordRemoteId'),
      operationType: SyncOperationType.fromWireName(
        _readString(json, 'operationType'),
      ),
      baseVersion: _readNullableInt(json, 'baseVersion'),
      payloadJson: _readString(json, 'payloadJson'),
      createdAt: _readDateTime(json, 'createdAt'),
    );
  }

  final String operationId;
  final String tableName;
  final String recordRemoteId;
  final SyncOperationType operationType;
  final int? baseVersion;
  final String payloadJson;
  final DateTime createdAt;

  Map<String, dynamic> toJson() {
    var sanitizedPayloadJson = payloadJson;
    Map<String, dynamic>? finalPayload;
    try {
      final decoded = jsonDecode(payloadJson);
      if (decoded is Map<String, dynamic>) {
        if (decoded.containsKey('changedFields')) {
          decoded.remove('changedFields');
        }
        // Local-only conflict data, never sent.
        decoded.remove(SyncLocalDelta.payloadKey);

        if (tableName == 'tracker_items') {
          final schedule = decoded['schedule_json'];
          if (schedule == null) {
            decoded['schedule_json'] = <String, dynamic>{};
          } else if (schedule is String) {
            if (schedule.trim().isEmpty) {
              decoded['schedule_json'] = <String, dynamic>{};
            } else {
              try {
                final parsed = jsonDecode(schedule);
                if (parsed is Map || parsed is List) {
                  decoded['schedule_json'] = parsed;
                } else {
                  decoded['schedule_json'] = <String, dynamic>{};
                }
              } catch (_) {
                decoded['schedule_json'] = <String, dynamic>{};
              }
            }
          }
        }
        // The server stores metadata_json only when it is a JSON object,
        // and writes `{}` when it is missing. Operations queued by builds
        // before 2026-11-17 lack it; for daily amal items their
        // schedule_json is the whole metadata (CLAUDE.md section 82).
        if (ItemMetadataSync.itemTables.contains(tableName)) {
          if (decoded.containsKey('metadata_json')) {
            decoded['metadata_json'] = ItemMetadataSync.decode(
              decoded['metadata_json'],
            );
          } else if (tableName == 'tracker_items') {
            final schedule = ItemMetadataSync.decode(decoded['schedule_json']);
            if (schedule.isNotEmpty) decoded['metadata_json'] = schedule;
          }
        }
        finalPayload = decoded;
        sanitizedPayloadJson = jsonEncode(decoded);
      }
    } catch (_) {
      // Ignore JSON parse errors here, let the server or caller handle it.
    }

    return {
      'operationId': operationId,
      'tableName': tableName,
      'recordRemoteId': recordRemoteId,
      'operationType': operationType.wireName,
      'baseVersion': baseVersion,
      'payloadJson': sanitizedPayloadJson,
      'payload': ?finalPayload,
      'createdAt': createdAt.toUtc().toIso8601String(),
    };
  }
}

final class SyncPushRequest {
  SyncPushRequest({
    required this.deviceId,
    required List<PendingSyncOperation> operations,
  }) : operations = List<PendingSyncOperation>.unmodifiable(operations) {
    if (deviceId.trim().isEmpty) {
      throw ArgumentError.value(deviceId, 'deviceId', 'Must not be empty.');
    }
  }

  factory SyncPushRequest.fromJson(Map<String, dynamic> json) {
    _expectKeys(json, const {'deviceId', 'operations'}, 'SyncPushRequest');

    return SyncPushRequest(
      deviceId: _readString(json, 'deviceId'),
      operations: _readList(
        json,
        'operations',
      ).map(_readOperationObject).toList(growable: false),
    );
  }

  final String deviceId;
  final List<PendingSyncOperation> operations;

  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'operations': [for (final operation in operations) operation.toJson()],
    };
  }
}

final class SyncPushAccepted {
  const SyncPushAccepted({
    required this.operationId,
    this.tableName,
    this.recordRemoteId,
    this.serverVersion,
    this.serverUpdatedAt,
  });

  factory SyncPushAccepted.fromJson(Map<String, dynamic> json) {
    _expectRequiredAndAllowedKeys(
      json,
      requiredKeys: const {'operationId'},
      allowedKeys: const {
        'operationId',
        'tableName',
        'recordRemoteId',
        'serverVersion',
        'serverUpdatedAt',
      },
      typeName: 'SyncPushAccepted',
    );
    final tableName = _readOptionalString(json, 'tableName');
    if (tableName != null) {
      Phase6SyncTables.requireAllowed(tableName);
    }
    return SyncPushAccepted(
      operationId: _readString(json, 'operationId'),
      tableName: tableName,
      recordRemoteId: _readOptionalString(json, 'recordRemoteId'),
      serverVersion: _readOptionalInt(json, 'serverVersion'),
      serverUpdatedAt: _readOptionalDateTime(json, 'serverUpdatedAt'),
    );
  }

  final String operationId;
  final String? tableName;
  final String? recordRemoteId;
  final int? serverVersion;
  final DateTime? serverUpdatedAt;

  Map<String, dynamic> toJson() {
    return {
      'operationId': operationId,
      if (tableName != null) 'tableName': tableName,
      if (recordRemoteId != null) 'recordRemoteId': recordRemoteId,
      if (serverVersion != null) 'serverVersion': serverVersion,
      if (serverUpdatedAt != null)
        'serverUpdatedAt': serverUpdatedAt!.toUtc().toIso8601String(),
    };
  }
}

final class SyncPushRejected {
  const SyncPushRejected({
    required this.operationId,
    required this.reasonCode,
    required this.message,
    this.tableName,
    this.recordRemoteId,
  });

  factory SyncPushRejected.fromJson(Map<String, dynamic> json) {
    _expectRequiredAndAllowedKeys(
      json,
      requiredKeys: const {'operationId', 'message'},
      allowedKeys: const {
        'operationId',
        'tableName',
        'recordRemoteId',
        'reasonCode',
        'reason',
        'message',
      },
      typeName: 'SyncPushRejected',
    );
    final tableName = _readOptionalString(json, 'tableName');
    if (tableName != null) {
      Phase6SyncTables.requireAllowed(tableName);
    }
    return SyncPushRejected(
      operationId: _readString(json, 'operationId'),
      tableName: tableName,
      recordRemoteId: _readOptionalString(json, 'recordRemoteId'),
      reasonCode: _readStringFromAny(json, const ['reasonCode', 'reason']),
      message: _readString(json, 'message'),
    );
  }

  final String operationId;
  final String reasonCode;
  final String message;
  final String? tableName;
  final String? recordRemoteId;

  Map<String, dynamic> toJson() {
    return {
      'operationId': operationId,
      if (tableName != null) 'tableName': tableName,
      if (recordRemoteId != null) 'recordRemoteId': recordRemoteId,
      'reasonCode': reasonCode,
      'message': message,
    };
  }
}

final class SyncPushConflict {
  SyncPushConflict({
    required this.operationId,
    required this.tableName,
    required this.recordRemoteId,
    required this.operationType,
    required this.baseVersion,
    required this.serverVersion,
    required Map<String, dynamic> localPayload,
    required Map<String, dynamic> serverPayload,
    required this.resolutionHint,
    this.serverUpdatedAt,
  }) : localPayload = Map<String, dynamic>.unmodifiable(localPayload),
       serverPayload = Map<String, dynamic>.unmodifiable(serverPayload) {
    Phase6SyncTables.requireAllowed(tableName);
  }

  factory SyncPushConflict.fromJson(Map<String, dynamic> json) {
    _expectRequiredAndAllowedKeys(
      json,
      requiredKeys: const {
        'operationId',
        'tableName',
        'recordRemoteId',
        'serverVersion',
      },
      allowedKeys: const {
        'operationId',
        'tableName',
        'recordRemoteId',
        'operationType',
        'baseVersion',
        'serverVersion',
        'serverUpdatedAt',
        'localPayload',
        'serverPayload',
        'serverPayloadJson',
        'resolutionHint',
      },
      typeName: 'SyncPushConflict',
    );

    final opTypeStr = json['operationType'] as String?;
    final opType = opTypeStr != null
        ? SyncOperationType.fromWireName(opTypeStr)
        : SyncOperationType.upsert;

    final localPayload =
        (json['localPayload'] as Map?)?.cast<String, dynamic>() ??
        <String, dynamic>{};
    final serverPayload =
        (json['serverPayload'] as Map?)?.cast<String, dynamic>() ??
        (json['serverPayloadJson'] as Map?)?.cast<String, dynamic>() ??
        <String, dynamic>{};

    final serverUpdatedAt =
        _readOptionalDateTime(json, 'serverUpdatedAt') ??
        _readOptionalDateTime(serverPayload, 'serverUpdatedAt') ??
        _readOptionalDateTime(serverPayload, 'server_updated_at');

    return SyncPushConflict(
      operationId: _readString(json, 'operationId'),
      tableName: _readString(json, 'tableName'),
      recordRemoteId: _readString(json, 'recordRemoteId'),
      operationType: opType,
      baseVersion: _readNullableInt(json, 'baseVersion'),
      serverVersion: _readInt(json, 'serverVersion'),
      serverUpdatedAt: serverUpdatedAt,
      localPayload: localPayload,
      serverPayload: serverPayload,
      resolutionHint:
          _readOptionalString(json, 'resolutionHint') ?? 'version_mismatch',
    );
  }

  final String operationId;
  final String tableName;
  final String recordRemoteId;
  final SyncOperationType operationType;
  final int? baseVersion;
  final int serverVersion;
  final DateTime? serverUpdatedAt;
  final Map<String, dynamic> localPayload;
  final Map<String, dynamic> serverPayload;
  final String resolutionHint;

  Map<String, dynamic> get serverPayloadJson => serverPayload;

  Map<String, dynamic> toJson() {
    return {
      'operationId': operationId,
      'tableName': tableName,
      'recordRemoteId': recordRemoteId,
      'operationType': operationType.wireName,
      'baseVersion': baseVersion,
      'serverVersion': serverVersion,
      if (serverUpdatedAt != null)
        'serverUpdatedAt': serverUpdatedAt!.toUtc().toIso8601String(),
      'localPayload': localPayload,
      'serverPayload': serverPayload,
      'resolutionHint': resolutionHint,
    };
  }
}

final class SyncPushResponse {
  SyncPushResponse({
    required List<SyncPushAccepted> accepted,
    required List<SyncPushConflict> conflicts,
    required List<SyncPushRejected> rejected,
  }) : accepted = List<SyncPushAccepted>.unmodifiable(accepted),
       conflicts = List<SyncPushConflict>.unmodifiable(conflicts),
       rejected = List<SyncPushRejected>.unmodifiable(rejected);

  factory SyncPushResponse.fromJson(Map<String, dynamic> json) {
    _expectKeys(json, const {
      'accepted',
      'conflicts',
      'rejected',
    }, 'SyncPushResponse');

    return SyncPushResponse(
      accepted: _readList(
        json,
        'accepted',
      ).map(_readAcceptedObject).toList(growable: false),
      conflicts: _readList(
        json,
        'conflicts',
      ).map(_readConflictObject).toList(growable: false),
      rejected: _readList(
        json,
        'rejected',
      ).map(_readRejectedObject).toList(growable: false),
    );
  }

  final List<SyncPushAccepted> accepted;
  final List<SyncPushConflict> conflicts;
  final List<SyncPushRejected> rejected;

  Map<String, dynamic> toJson() {
    return {
      'accepted': [for (final operation in accepted) operation.toJson()],
      'conflicts': [for (final conflict in conflicts) conflict.toJson()],
      'rejected': [for (final operation in rejected) operation.toJson()],
    };
  }
}

PendingSyncOperation _readOperationObject(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw FormatException('Expected operation to be a JSON object.', value);
  }
  return PendingSyncOperation.fromJson(value);
}

SyncPushAccepted _readAcceptedObject(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw FormatException(
      'Expected accepted entry to be a JSON object.',
      value,
    );
  }
  return SyncPushAccepted.fromJson(value);
}

SyncPushConflict _readConflictObject(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw FormatException(
      'Expected conflict entry to be a JSON object.',
      value,
    );
  }
  return SyncPushConflict.fromJson(value);
}

SyncPushRejected _readRejectedObject(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw FormatException(
      'Expected rejected entry to be a JSON object.',
      value,
    );
  }
  return SyncPushRejected.fromJson(value);
}

void _expectKeys(
  Map<String, dynamic> json,
  Set<String> expectedKeys,
  String typeName,
) {
  final actualKeys = json.keys.toSet();
  if (actualKeys.length != expectedKeys.length ||
      !actualKeys.containsAll(expectedKeys)) {
    throw FormatException(
      '$typeName JSON keys must be exactly ${expectedKeys.join(', ')}.',
      json,
    );
  }
}

void _expectRequiredAndAllowedKeys(
  Map<String, dynamic> json, {
  required Set<String> requiredKeys,
  required Set<String> allowedKeys,
  required String typeName,
}) {
  final actualKeys = json.keys.toSet();
  if (!actualKeys.containsAll(requiredKeys) ||
      actualKeys.difference(allowedKeys).isNotEmpty) {
    throw FormatException(
      '$typeName JSON keys must contain ${requiredKeys.join(', ')} and only '
      '${allowedKeys.join(', ')}.',
      json,
    );
  }
}

String _readString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Expected "$key" to be a non-empty string.', value);
  }
  return value;
}

String? _readOptionalString(Map<String, dynamic> json, String key) {
  if (!json.containsKey(key) || json[key] == null) return null;
  return _readString(json, key);
}

String _readStringFromAny(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    if (json.containsKey(key) && json[key] != null) {
      return _readString(json, key);
    }
  }
  throw FormatException(
    'Expected one of ${keys.join(', ')} to be a non-empty string.',
    json,
  );
}

int _readInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('Expected "$key" to be an integer.', value);
  }
  return value;
}

int? _readNullableInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! int) {
    throw FormatException('Expected "$key" to be null or an integer.', value);
  }
  return value;
}

int? _readOptionalInt(Map<String, dynamic> json, String key) {
  if (!json.containsKey(key)) return null;
  return _readNullableInt(json, key);
}

DateTime _readDateTime(Map<String, dynamic> json, String key) {
  final value = _readString(json, key);
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    throw FormatException(
      'Expected "$key" to be an ISO-8601 timestamp.',
      value,
    );
  }
  return parsed.toUtc();
}

DateTime? _readOptionalDateTime(Map<String, dynamic> json, String key) {
  if (!json.containsKey(key) || json[key] == null) return null;
  return _readDateTime(json, key);
}

List<Object?> _readList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List) {
    throw FormatException('Expected "$key" to be a list.', value);
  }
  return List<Object?>.unmodifiable(value);
}
