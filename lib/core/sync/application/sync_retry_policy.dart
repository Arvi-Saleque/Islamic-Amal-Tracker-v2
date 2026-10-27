import '../../../src/core/database/database_enums.dart';

final class SyncRetryPolicy {
  const SyncRetryPolicy();

  static const List<Duration> backoffSchedule = [
    Duration(seconds: 10),
    Duration(seconds: 30),
    Duration(minutes: 2),
    Duration(minutes: 10),
    Duration(minutes: 30),
  ];

  /// Error messages of operations the server refused (as opposed to network
  /// or transport failures) start with this.
  static const serverRejectedPrefix = 'server_rejected:';

  /// After this many refusals an operation is treated as unsyncable: it is
  /// retried once a day only (in case a server fix lets it through), and it
  /// no longer blocks sign-out once the user agrees to drop it.
  static const unsyncableAfterAttempts = 5;
  static const unsyncableRetryInterval = Duration(hours: 24);

  static bool isUnsyncable({
    required String status,
    required int attemptCount,
    required String? errorMessage,
  }) {
    return status == SyncOutboxStatuses.failed &&
        attemptCount >= unsyncableAfterAttempts &&
        (errorMessage?.startsWith(serverRejectedPrefix) ?? false);
  }

  bool isEligible({
    required String status,
    required int attemptCount,
    required DateTime? lastAttemptAt,
    required DateTime now,
    String? errorMessage,
  }) {
    if (attemptCount < 0) {
      throw ArgumentError.value(
        attemptCount,
        'attemptCount',
        'Must be non-negative.',
      );
    }

    if (status == SyncOutboxStatuses.pending) {
      return _isBackoffSatisfied(
        attemptCount: attemptCount,
        lastAttemptAt: lastAttemptAt,
        now: now,
      );
    }

    if (status == SyncOutboxStatuses.failed) {
      if (isUnsyncable(
        status: status,
        attemptCount: attemptCount,
        errorMessage: errorMessage,
      )) {
        return lastAttemptAt == null ||
            !now.toUtc().isBefore(
              lastAttemptAt.toUtc().add(unsyncableRetryInterval),
            );
      }
      return _isBackoffSatisfied(
        attemptCount: attemptCount,
        lastAttemptAt: lastAttemptAt,
        now: now,
      );
    }

    return false;
  }

  Duration backoffForAttempt(int attemptCount) {
    if (attemptCount < 0) {
      throw ArgumentError.value(
        attemptCount,
        'attemptCount',
        'Must be non-negative.',
      );
    }
    if (attemptCount == 0) {
      return Duration.zero;
    }
    final scheduleIndex = attemptCount - 1;
    if (scheduleIndex >= backoffSchedule.length) {
      return backoffSchedule.last;
    }
    return backoffSchedule[scheduleIndex];
  }

  bool _isBackoffSatisfied({
    required int attemptCount,
    required DateTime? lastAttemptAt,
    required DateTime now,
  }) {
    if (attemptCount == 0 || lastAttemptAt == null) {
      return true;
    }

    final nextAttemptAt = lastAttemptAt.toUtc().add(
      backoffForAttempt(attemptCount),
    );
    return !now.toUtc().isBefore(nextAttemptAt);
  }
}
