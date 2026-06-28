part of 'reminder_repository.dart';

Future<void> _requireActiveTrackerItemReminderTarget({
  required AppDatabase database,
  required ReminderTargetType targetType,
  required String targetId,
}) async {
  if (targetType != ReminderTargetType.trackerItem) {
    return;
  }

  final item = await (database.select(
    database.trackerItems,
  )..where((item) => item.id.equals(targetId))).getSingleOrNull();

  if (item == null || item.isArchived || item.deletedAt != null) {
    throw ArgumentError.value(
      targetId,
      'targetId',
      'Tracker item must exist and be active before adding a reminder.',
    );
  }
}

Future<void> _setTrackerItemReminderFlag(
  TrackerRepository trackerRepository,
  ReminderTargetType targetType,
  String targetId,
  bool enabled,
) async {
  if (targetType != ReminderTargetType.trackerItem) {
    return;
  }

  await trackerRepository.updateTrackerItemReminderEnabled(
    trackerItemId: targetId,
    enabled: enabled,
  );
}
