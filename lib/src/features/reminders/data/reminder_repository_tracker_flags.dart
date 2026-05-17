part of 'reminder_repository.dart';

Future<void> _setTrackerItemReminderFlag(
  AppDatabase database,
  ReminderTargetType targetType,
  String targetId,
  bool enabled,
  DateTime updatedAt,
) async {
  if (targetType != ReminderTargetType.trackerItem) {
    return;
  }

  await (database.update(
    database.trackerItems,
  )..where((item) => item.id.equals(targetId))).write(
    TrackerItemsCompanion(
      reminderEnabled: Value(enabled),
      syncStatus: Value(SyncStatus.pendingUpdate.value),
      updatedAt: Value(updatedAt),
    ),
  );
}
