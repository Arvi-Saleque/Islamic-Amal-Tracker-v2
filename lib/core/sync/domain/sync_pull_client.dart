import 'sync_pull_models.dart';

abstract interface class SyncPullClient {
  Future<SyncPullResponse> pull(SyncPullRequest request);
}

abstract class SyncPullException implements Exception {
  const SyncPullException(this.message, {this.cause, this.stackTrace});

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType: $message';
}

final class TransientSyncPullException extends SyncPullException {
  const TransientSyncPullException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}

final class InvalidSyncPullResponseException extends SyncPullException {
  const InvalidSyncPullResponseException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}

final class SyncPullAuthException extends SyncPullException {
  const SyncPullAuthException(super.message, {super.cause, super.stackTrace});
}
