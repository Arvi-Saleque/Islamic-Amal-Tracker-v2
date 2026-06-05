class SyncLimits {
  const SyncLimits._();

  static const int pushBatchSize = 50;
  static const int pullPageSize = 500;
  static const int bootstrapPageSize = 500;
  static const Duration staleSyncingAfter = Duration(minutes: 10);
}
