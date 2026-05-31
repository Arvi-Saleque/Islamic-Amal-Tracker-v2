import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/sync_architecture.dart';

void main() {
  group('SyncArchitectureDecision', () {
    test('freezes the Phase 0 backend architecture choices', () {
      expect(SyncArchitectureDecision.localDb, LocalDatabaseEngine.driftSqlite);
      expect(
        SyncArchitectureDecision.cloudDb,
        CloudDatabaseEngine.supabasePostgres,
      );
      expect(SyncArchitectureDecision.auth, AuthProviderKind.supabaseAuth);
      expect(
        SyncArchitectureDecision.syncStyle,
        SyncStyle.offlineFirstLocalFirst,
      );
      expect(
        SyncArchitectureDecision.syncMethod,
        SyncMethod.outboxIncrementalPull,
      );
      expect(SyncArchitectureDecision.deleteMethod, DeleteMethod.softDelete);
      expect(
        SyncArchitectureDecision.cloudIdentity,
        CloudIdentityStrategy.localGeneratedRemoteIdUuid,
      );
      expect(
        SyncArchitectureDecision.conflictStrategy,
        ConflictStrategy.versionBased,
      );
      expect(
        SyncArchitectureDecision.restoreStrategy,
        RestoreStrategy.bootstrapSync,
      );
      expect(SyncArchitectureDecision.screensMayReadBackendDirectly, isFalse);
    });

    test('documents the backend boundary rule', () {
      expect(
        SyncArchitectureDecision.architectureRule,
        contains('local Drift'),
      );
      expect(SyncArchitectureDecision.architectureRule, contains('Backend'));
      expect(SyncArchitectureDecision.architectureRule, contains('sync'));
      expect(SyncArchitectureDecision.architectureRule, contains('backup'));
      expect(SyncArchitectureDecision.architectureRule, contains('restore'));
    });
  });
}
