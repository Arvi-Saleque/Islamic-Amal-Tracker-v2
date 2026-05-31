enum LocalDatabaseEngine { driftSqlite }

enum CloudDatabaseEngine { supabasePostgres }

enum AuthProviderKind { supabaseAuth }

enum SyncStyle { offlineFirstLocalFirst }

enum SyncMethod { outboxIncrementalPull }

enum DeleteMethod { softDelete }

enum CloudIdentityStrategy { localGeneratedRemoteIdUuid }

enum ConflictStrategy { versionBased }

enum RestoreStrategy { bootstrapSync }

class SyncArchitectureDecision {
  const SyncArchitectureDecision._();

  static const localDb = LocalDatabaseEngine.driftSqlite;
  static const cloudDb = CloudDatabaseEngine.supabasePostgres;
  static const auth = AuthProviderKind.supabaseAuth;
  static const syncStyle = SyncStyle.offlineFirstLocalFirst;
  static const syncMethod = SyncMethod.outboxIncrementalPull;
  static const deleteMethod = DeleteMethod.softDelete;
  static const cloudIdentity = CloudIdentityStrategy.localGeneratedRemoteIdUuid;
  static const conflictStrategy = ConflictStrategy.versionBased;
  static const restoreStrategy = RestoreStrategy.bootstrapSync;

  static const screensMayReadBackendDirectly = false;

  static const architectureRule =
      'App screens read from local Drift only. Backend is used only for sync, backup, restore, auth, and future shared features.';
}
