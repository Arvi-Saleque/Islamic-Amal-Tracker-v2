final class SyncRemoteId {
  SyncRemoteId(String value)
    : value = _validateSyncIdValue(value, 'SyncRemoteId');

  final String value;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SyncRemoteId && other.value == value;
  }

  @override
  int get hashCode => Object.hash(SyncRemoteId, value);

  @override
  String toString() => 'SyncRemoteId(${_safeIdPreview(value)})';
}

final class SyncOperationId {
  SyncOperationId(String value)
    : value = _validateSyncIdValue(value, 'SyncOperationId');

  final String value;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SyncOperationId && other.value == value;
  }

  @override
  int get hashCode => Object.hash(SyncOperationId, value);

  @override
  String toString() => 'SyncOperationId(${_safeIdPreview(value)})';
}

final class SyncDeviceId {
  SyncDeviceId(String value)
    : value = _validateSyncIdValue(value, 'SyncDeviceId');

  final String value;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SyncDeviceId && other.value == value;
  }

  @override
  int get hashCode => Object.hash(SyncDeviceId, value);

  @override
  String toString() => 'SyncDeviceId(${_safeIdPreview(value)})';
}

final class SyncUserId {
  SyncUserId(String value) : value = _validateSyncIdValue(value, 'SyncUserId');

  final String value;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SyncUserId && other.value == value;
  }

  @override
  int get hashCode => Object.hash(SyncUserId, value);

  @override
  String toString() => 'SyncUserId(${_safeIdPreview(value)})';
}

final class SyncCursor {
  SyncCursor(String value) : value = _validateSyncIdValue(value, 'SyncCursor');

  final String value;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SyncCursor && other.value == value;
  }

  @override
  int get hashCode => Object.hash(SyncCursor, value);

  @override
  String toString() => 'SyncCursor(${_safeIdPreview(value)})';
}

String _validateSyncIdValue(String value, String typeName) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, 'value', '$typeName cannot be empty.');
  }

  return value;
}

String _safeIdPreview(String value) {
  if (value.length <= 8) {
    return 'length:${value.length}';
  }

  return '${value.substring(0, 8)}...length:${value.length}';
}
