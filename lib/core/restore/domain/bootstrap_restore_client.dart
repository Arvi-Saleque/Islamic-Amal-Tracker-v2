import 'bootstrap_restore_models.dart';

abstract interface class BootstrapRestoreClient {
  Future<BootstrapRestoreResponse> bootstrapRestore({
    required String deviceId,
    required int schemaVersion,
    String? snapshotCursor,
    String? sinceCursor,
  });
}

abstract class BootstrapRestoreException implements Exception {
  const BootstrapRestoreException(this.message, {this.cause, this.stackTrace});

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType: $message';
}

final class BootstrapRestoreAuthException extends BootstrapRestoreException {
  const BootstrapRestoreAuthException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}

final class TransientBootstrapRestoreException
    extends BootstrapRestoreException {
  const TransientBootstrapRestoreException(
    super.message, {
    super.cause,
    super.stackTrace,
  });

  @override
  String toString() {
    if (cause != null) {
      return '$message ($cause)';
    }
    return message;
  }
}
