import 'phase7_pull_tables.dart';
import 'sync_enums.dart';

final class SyncPullRequest {
  SyncPullRequest({
    required this.deviceId,
    required this.sinceCursor,
    this.limit,
  }) {
    if (deviceId.trim().isEmpty) {
      throw ArgumentError.value(deviceId, 'deviceId', 'Must not be empty.');
    }
    if (limit != null && limit! <= 0) {
      throw ArgumentError.value(limit, 'limit', 'Must be positive.');
    }
  }

  final String deviceId;
  final String? sinceCursor;
  final int? limit;

  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'sinceCursor': sinceCursor,
      if (limit != null) 'limit': limit,
    };
  }
}

final class SyncPullChange {
  SyncPullChange({
    required this.tableName,
    required this.remoteId,
    required this.operation,
    required this.serverVersion,
    required this.version,
    required this.deletedAt,
    required Map<String, dynamic> payload,
  }) : payload = Map<String, dynamic>.unmodifiable(payload) {
    Phase7PullTables.requireAllowed(tableName);
    if (remoteId.trim().isEmpty) {
      throw ArgumentError.value(remoteId, 'remoteId', 'Must not be empty.');
    }
    if (serverVersion < 0) {
      throw ArgumentError.value(
        serverVersion,
        'serverVersion',
        'Must be non-negative.',
      );
    }
    if (version < 1) {
      throw ArgumentError.value(version, 'version', 'Must be positive.');
    }
  }

  factory SyncPullChange.fromJson(Map<String, dynamic> json) {
    _expectKeys(json, const {
      'table',
      'remoteId',
      'operation',
      'serverVersion',
      'version',
      'deletedAt',
      'payload',
    }, 'SyncPullChange');

    return SyncPullChange(
      tableName: _readString(json, 'table'),
      remoteId: _readString(json, 'remoteId'),
      operation: SyncOperationType.fromWireName(_readString(json, 'operation')),
      serverVersion: _readInt(json, 'serverVersion'),
      version: _readInt(json, 'version'),
      deletedAt: _readOptionalDateTime(json, 'deletedAt'),
      payload: _readMap(json, 'payload'),
    );
  }

  final String tableName;
  final String remoteId;
  final SyncOperationType operation;
  final int serverVersion;
  final int version;
  final DateTime? deletedAt;
  final Map<String, dynamic> payload;

  Map<String, dynamic> toJson() {
    return {
      'table': tableName,
      'remoteId': remoteId,
      'operation': operation.wireName,
      'serverVersion': serverVersion,
      'version': version,
      'deletedAt': deletedAt?.toUtc().toIso8601String(),
      'payload': payload,
    };
  }
}

final class SyncPullResponse {
  SyncPullResponse({
    required this.serverCursor,
    required List<SyncPullChange> changes,
    this.hasMore = false,
  }) : changes = List<SyncPullChange>.unmodifiable(changes) {
    if (serverCursor.trim().isEmpty) {
      throw ArgumentError.value(
        serverCursor,
        'serverCursor',
        'Must not be empty.',
      );
    }
  }

  factory SyncPullResponse.fromJson(Map<String, dynamic> json) {
    _expectKeys(
      json,
      const {'serverCursor', 'changes'},
      'SyncPullResponse',
      allowExtraKeys: {'hasMore'},
    );

    return SyncPullResponse(
      serverCursor: _readString(json, 'serverCursor'),
      changes: _readList(
        json,
        'changes',
      ).map(_readChangeObject).toList(growable: false),
      hasMore: _readOptionalBool(json, 'hasMore') ?? false,
    );
  }

  final String serverCursor;
  final List<SyncPullChange> changes;
  final bool hasMore;

  Map<String, dynamic> toJson() {
    return {
      'serverCursor': serverCursor,
      'changes': [for (final change in changes) change.toJson()],
      'hasMore': hasMore,
    };
  }
}

SyncPullChange _readChangeObject(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw FormatException('Expected pull change to be a JSON object.', value);
  }
  return SyncPullChange.fromJson(value);
}

void _expectKeys(
  Map<String, dynamic> json,
  Set<String> expectedKeys,
  String typeName, {
  Set<String> allowExtraKeys = const {},
}) {
  final actualKeys = json.keys.toSet();
  if (!actualKeys.containsAll(expectedKeys) ||
      actualKeys.difference(expectedKeys.union(allowExtraKeys)).isNotEmpty) {
    throw FormatException(
      '$typeName JSON keys must contain at least ${expectedKeys.join(', ')}.',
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
  if (value is int) return value;
  if (value is num && value % 1 == 0) return value.toInt();
  throw FormatException('Expected "$key" to be an integer.', value);
}

DateTime? _readOptionalDateTime(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String || value.trim().isEmpty) {
    throw FormatException(
      'Expected "$key" to be an ISO-8601 timestamp.',
      value,
    );
  }
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    throw FormatException(
      'Expected "$key" to be an ISO-8601 timestamp.',
      value,
    );
  }
  return parsed.toUtc();
}

Map<String, dynamic> _readMap(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! Map<String, dynamic>) {
    throw FormatException('Expected "$key" to be a JSON object.', value);
  }
  return Map<String, dynamic>.unmodifiable(value);
}

List<Object?> _readList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List) {
    throw FormatException('Expected "$key" to be a list.', value);
  }
  return List<Object?>.unmodifiable(value);
}

bool? _readOptionalBool(Map<String, dynamic> json, String key) {
  if (!json.containsKey(key)) return null;
  final value = json[key];
  if (value is! bool) {
    throw FormatException('Expected "$key" to be a boolean.', value);
  }
  return value;
}
