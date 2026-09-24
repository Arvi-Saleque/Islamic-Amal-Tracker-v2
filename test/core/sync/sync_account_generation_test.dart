import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_account_generation.dart';

void main() {
  test('capturing a stale account cannot replace the active account', () {
    final guard = SyncAccountGenerationGuard();
    final active = guard.activateUser('user-b');

    final stale = guard.capture('user-a');

    expect(guard.isCurrent(stale), isFalse);
    expect(guard.isCurrent(active), isTrue);
  });

  test('invalidation rejects an earlier snapshot of the same account', () {
    final guard = SyncAccountGenerationGuard();
    final earlier = guard.activateUser('user-a');

    guard
      ..invalidate()
      ..activateUser('user-a');

    expect(guard.isCurrent(earlier), isFalse);
    expect(guard.isCurrent(guard.capture('user-a')), isTrue);
  });
}
