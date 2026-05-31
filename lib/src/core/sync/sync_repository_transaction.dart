import '../database/app_database.dart';

/// Runs a repository-owned local mutation and its outbox enqueue atomically.
///
/// Repository methods remain responsible for mapping their table-specific
/// payloads and enqueueing the matching outbox operation inside [action].
class SyncRepositoryTransaction {
  const SyncRepositoryTransaction(this._database);

  final AppDatabase _database;

  Future<T> runSyncWrite<T>(Future<T> Function() action) {
    return _database.transaction(action);
  }
}
