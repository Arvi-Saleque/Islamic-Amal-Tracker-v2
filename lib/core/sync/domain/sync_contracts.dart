abstract interface class SyncPayloadMapper<LocalRow> {
  Map<String, dynamic> toPayload(LocalRow row);
}

abstract interface class SyncRemoteApplier<RemotePayload> {
  Future<void> applyRemoteUpsert(RemotePayload payload);

  Future<void> applyRemoteDelete(RemotePayload payload);
}

abstract interface class SyncClock {
  DateTime nowUtc();
}
