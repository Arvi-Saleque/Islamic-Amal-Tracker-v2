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

  bool isEligible({
    required String status,
    required int attemptCount,
    required DateTime? lastAttemptAt,
    required DateTime now,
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
