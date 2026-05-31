import '../domain/sync_requests.dart';
import '../domain/sync_responses.dart';

abstract interface class SyncBackendClient {
  Future<PushSyncResponse> pushOperations(PushSyncRequest request);

  Future<PullSyncResponse> pullChanges(PullSyncRequest request);

  Future<BootstrapRestoreResponse> bootstrapRestore(
    BootstrapRestoreRequest request,
  );
}
