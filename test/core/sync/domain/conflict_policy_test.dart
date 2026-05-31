import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/conflict_policy.dart';

void main() {
  group('DefaultConflictPolicy', () {
    late DefaultConflictPolicy policy;

    setUp(() {
      policy = DefaultConflictPolicy();
    });

    test('delete wins over update for tracker definitions (tracker_items)', () {
      final input = VersionConflictInput(
        tableName: 'tracker_items',
        recordRemoteId: 'id-1',
        localBaseVersion: 1,
        serverVersion: 2,
        localPayload: {},
        serverPayload: {},
        localDeletedAt: DateTime.now(),
        serverDeletedAt: null,
      );

      final decision = policy.resolveVersionConflict(input);
      expect(decision.kind, ConflictResolutionKind.deleteWins);
      expect(decision.reason, contains('delete wins'));
    });

    test('unknown table uses manualReview', () {
      const input = VersionConflictInput(
        tableName: 'unknown_table',
        recordRemoteId: 'id-2',
        localBaseVersion: 1,
        serverVersion: 2,
        localPayload: {},
        serverPayload: {},
      );

      final decision = policy.resolveVersionConflict(input);
      expect(decision.kind, ConflictResolutionKind.manualReview);
      expect(decision.reason, contains('unknown table'));
    });

    test('prayer_logs does not silently accept server', () {
      const input = VersionConflictInput(
        tableName: 'prayer_logs',
        recordRemoteId: 'id-3',
        localBaseVersion: 1,
        serverVersion: 2,
        localPayload: {},
        serverPayload: {},
      );

      final decision = policy.resolveVersionConflict(input);
      expect(decision.kind, isNot(ConflictResolutionKind.acceptServer));
      expect(decision.kind, ConflictResolutionKind.manualReview);
      expect(decision.reason, contains('field-level merge'));
    });

    test('reflection_logs delete wins', () {
      final input = VersionConflictInput(
        tableName: 'reflection_logs',
        recordRemoteId: 'id-4',
        localBaseVersion: 1,
        serverVersion: 2,
        localPayload: {},
        serverPayload: {},
        serverDeletedAt: DateTime.now(),
      );

      final decision = policy.resolveVersionConflict(input);
      expect(decision.kind, ConflictResolutionKind.deleteWins);
      expect(decision.reason, contains('delete wins'));
    });
  });
}
