part of 'reminder_repository.dart';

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
