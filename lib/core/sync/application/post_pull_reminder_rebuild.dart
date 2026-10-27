import '../../../src/core/database/database_enums.dart';
import '../data/sync_metadata_repository.dart';
import '../domain/sync_pull_models.dart';
import '../domain/sync_table_names.dart';

/// Rebuilds reminders after a pull brought reminder changes, and keeps
/// trying until one rebuild succeeds.
///
/// The pull cursor is saved before the rebuild runs, so a failed rebuild
/// used to be lost: the same changes never come back. A pending flag in sync
/// metadata now survives until a rebuild reports success, and every later
/// pull run retries it.
final class PostPullReminderRebuild {
  const PostPullReminderRebuild({
    required SyncMetadataRepository metadataRepository,
    required Future<bool> Function(bool Function() isCurrent) rebuild,
  }) : _metadataRepository = metadataRepository,
       _rebuild = rebuild;

  final SyncMetadataRepository _metadataRepository;

  /// Returns true when the reminders were rescheduled.
  final Future<bool> Function(bool Function() isCurrent) _rebuild;

  static const _pendingValue = '1';

  /// Called for each pulled page.
  Future<void> onPulledChanges(
    List<SyncPullChange> changes,
    bool Function() isCurrent,
  ) async {
    if (!isCurrent()) return;
    if (!hasReminderTableChange(changes)) return;
    final adoptionMergePending = await _metadataRepository.getMetadataValue(
      SyncMetadataKeys.pullBeforePushPending,
    );
    if (adoptionMergePending != null && adoptionMergePending.isNotEmpty) {
      // Guest copies and the account's copies of the core reminders are both
      // on the phone until the merge after this pull. Rebuilding now would
      // let the duplicate repair switch off the account's own copy, so wait
      // for the merge; retryIfPending runs right after it.
      await markPending();
      return;
    }
    await _run(isCurrent);
  }

  /// Called once after a pull run finished without errors.
  Future<void> retryIfPending(bool Function() isCurrent) async {
    if (!isCurrent()) return;
    if (!await isPending()) return;
    await _run(isCurrent);
  }

  Future<bool> isPending() async {
    final value = await _metadataRepository.getMetadataValue(
      SyncMetadataKeys.postPullReminderRebuildPending,
    );
    return value == _pendingValue;
  }

  Future<void> markPending() {
    return _metadataRepository.setMetadataValue(
      SyncMetadataKeys.postPullReminderRebuildPending,
      _pendingValue,
    );
  }

  Future<void> _run(bool Function() isCurrent) async {
    // Mark first, so a crash or a thrown error during the rebuild leaves the
    // flag set.
    await markPending();
    final rebuilt = await _rebuild(isCurrent);
    if (rebuilt && isCurrent()) {
      await _metadataRepository.setMetadataValue(
        SyncMetadataKeys.postPullReminderRebuildPending,
        null,
      );
    }
  }
}

bool hasReminderTableChange(List<SyncPullChange> changes) {
  return changes.any(
    (change) =>
        change.tableName == SyncTableNames.reminderCategories ||
        change.tableName == SyncTableNames.reminderRules,
  );
}
