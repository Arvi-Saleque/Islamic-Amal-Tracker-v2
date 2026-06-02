import 'sync_push_models.dart';

abstract interface class SyncPushClient {
  Future<SyncPushResponse> push(SyncPushRequest request);
}

abstract class SyncPushException implements Exception {
  const SyncPushException(this.message, {this.cause, this.stackTrace});

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType: $message';
}

final class TransientSyncPushException extends SyncPushException {
  const TransientSyncPushException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}

final class InvalidSyncPushResponseException extends SyncPushException {
  const InvalidSyncPushResponseException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}

final class SyncPushAuthException extends SyncPushException {
  const SyncPushAuthException(super.message, {super.cause, super.stackTrace});
}
