import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_retry_policy.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';

void main() {
  group('SyncRetryPolicy', () {
    const policy = SyncRetryPolicy();
    final now = DateTime.utc(2026, 6, 2, 12);

    test('attempt 0 is eligible immediately', () {
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.pending,
          attemptCount: 0,
          lastAttemptAt: null,
          now: now,
        ),
        isTrue,
      );
    });

    test('attempt 1 waits 10 seconds', () {
      final lastAttemptAt = now.subtract(const Duration(seconds: 9));

      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: 1,
          lastAttemptAt: lastAttemptAt,
          now: now,
        ),
        isFalse,
      );
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: 1,
          lastAttemptAt: now.subtract(const Duration(seconds: 10)),
          now: now,
        ),
        isTrue,
      );
      expect(policy.backoffForAttempt(1), const Duration(seconds: 10));
    });

    test('attempt 2 waits 30 seconds', () {
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: 2,
          lastAttemptAt: now.subtract(const Duration(seconds: 29)),
          now: now,
        ),
        isFalse,
      );
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: 2,
          lastAttemptAt: now.subtract(const Duration(seconds: 30)),
          now: now,
        ),
        isTrue,
      );
      expect(policy.backoffForAttempt(2), const Duration(seconds: 30));
    });

    test('attempt 3 waits 2 minutes', () {
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: 3,
          lastAttemptAt: now.subtract(const Duration(seconds: 119)),
          now: now,
        ),
        isFalse,
      );
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: 3,
          lastAttemptAt: now.subtract(const Duration(minutes: 2)),
          now: now,
        ),
        isTrue,
      );
      expect(policy.backoffForAttempt(3), const Duration(minutes: 2));
    });

    test('attempt 4 waits 10 minutes', () {
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: 4,
          lastAttemptAt: now.subtract(const Duration(minutes: 9, seconds: 59)),
          now: now,
        ),
        isFalse,
      );
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: 4,
          lastAttemptAt: now.subtract(const Duration(minutes: 10)),
          now: now,
        ),
        isTrue,
      );
      expect(policy.backoffForAttempt(4), const Duration(minutes: 10));
    });

    test('attempt 5 and beyond waits 30 minutes', () {
      for (final attemptCount in [5, 6, 50]) {
        expect(
          policy.isEligible(
            status: SyncOutboxStatuses.failed,
            attemptCount: attemptCount,
            lastAttemptAt: now.subtract(
              const Duration(minutes: 29, seconds: 59),
            ),
            now: now,
          ),
          isFalse,
        );
        expect(
          policy.isEligible(
            status: SyncOutboxStatuses.failed,
            attemptCount: attemptCount,
            lastAttemptAt: now.subtract(const Duration(minutes: 30)),
            now: now,
          ),
          isTrue,
        );
        expect(
          policy.backoffForAttempt(attemptCount),
          const Duration(minutes: 30),
        );
      }
    });

    test('network and auth unavailable failures remain retryable later', () {
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: 2,
          lastAttemptAt: now.subtract(const Duration(seconds: 30)),
          now: now,
        ),
        isTrue,
      );
    });

    test('conflict is not eligible', () {
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.conflict,
          attemptCount: 1,
          lastAttemptAt: now.subtract(const Duration(days: 1)),
          now: now,
        ),
        isFalse,
      );
    });

    test('synced and syncing operations are not eligible', () {
      for (final status in [
        SyncOutboxStatuses.synced,
        SyncOutboxStatuses.syncing,
      ]) {
        expect(
          policy.isEligible(
            status: status,
            attemptCount: 1,
            lastAttemptAt: now.subtract(const Duration(days: 1)),
            now: now,
          ),
          isFalse,
        );
      }
    });

    test('rejected or permanent failure statuses are not eligible', () {
      for (final status in ['rejected', 'permanent_failure']) {
        expect(
          policy.isEligible(
            status: status,
            attemptCount: 1,
            lastAttemptAt: now.subtract(const Duration(days: 1)),
            now: now,
          ),
          isFalse,
        );
      }
    });

    test('negative attempt counts are invalid', () {
      expect(
        () => policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: -1,
          lastAttemptAt: null,
          now: now,
        ),
        throwsArgumentError,
      );
    });
  });
}
