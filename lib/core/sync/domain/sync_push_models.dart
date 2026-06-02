import 'phase6_sync_tables.dart';
import 'sync_enums.dart';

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
    return {
      'operationId': operationId,
      'tableName': tableName,
      'recordRemoteId': recordRemoteId,
      'operationType': operationType.wireName,
      'baseVersion': baseVersion,
      'payloadJson': payloadJson,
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
  const SyncPushAccepted({required this.operationId});

  factory SyncPushAccepted.fromJson(Map<String, dynamic> json) {
    _expectKeys(json, const {'operationId'}, 'SyncPushAccepted');
    return SyncPushAccepted(operationId: _readString(json, 'operationId'));
  }

  final String operationId;

  Map<String, dynamic> toJson() => {'operationId': operationId};
}

final class SyncPushRejected {
  const SyncPushRejected({
    required this.operationId,
    required this.reasonCode,
    required this.message,
  });

  factory SyncPushRejected.fromJson(Map<String, dynamic> json) {
    _expectKeys(json, const {
      'operationId',
      'reasonCode',
      'message',
    }, 'SyncPushRejected');
    return SyncPushRejected(
      operationId: _readString(json, 'operationId'),
      reasonCode: _readString(json, 'reasonCode'),
      message: _readString(json, 'message'),
    );
  }

  final String operationId;
  final String reasonCode;
  final String message;

  Map<String, dynamic> toJson() {
    return {
      'operationId': operationId,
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
    required this.serverVersion,
    required Map<String, dynamic> serverPayloadJson,
  }) : serverPayloadJson = Map<String, dynamic>.unmodifiable(
         serverPayloadJson,
       ) {
    Phase6SyncTables.requireAllowed(tableName);
  }

  factory SyncPushConflict.fromJson(Map<String, dynamic> json) {
    _expectKeys(json, const {
      'operationId',
      'tableName',
      'recordRemoteId',
      'serverVersion',
      'serverPayloadJson',
    }, 'SyncPushConflict');

    return SyncPushConflict(
      operationId: _readString(json, 'operationId'),
      tableName: _readString(json, 'tableName'),
      recordRemoteId: _readString(json, 'recordRemoteId'),
      serverVersion: _readInt(json, 'serverVersion'),
      serverPayloadJson: _readMap(json, 'serverPayloadJson'),
    );
  }

  final String operationId;
  final String tableName;
  final String recordRemoteId;
  final int serverVersion;
  final Map<String, dynamic> serverPayloadJson;

  Map<String, dynamic> toJson() {
    return {
      'operationId': operationId,
      'tableName': tableName,
      'recordRemoteId': recordRemoteId,
      'serverVersion': serverVersion,
      'serverPayloadJson': serverPayloadJson,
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

String _readString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Expected "$key" to be a non-empty string.', value);
  }
  return value;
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

List<Object?> _readList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List) {
    throw FormatException('Expected "$key" to be a list.', value);
  }
  return List<Object?>.unmodifiable(value);
}

Map<String, dynamic> _readMap(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! Map<String, dynamic>) {
    throw FormatException('Expected "$key" to be a JSON object.', value);
  }
  return Map<String, dynamic>.unmodifiable(value);
}
