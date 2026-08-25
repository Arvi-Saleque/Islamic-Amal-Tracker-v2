import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../reminders/data/reminder_notification_service.dart';
import '../../data/tracker_repository.dart';

typedef TrackerArchiveOperation =
    Future<List<ReminderRule>> Function(String id);
typedef ReminderCancellation = Future<void> Function(ReminderRule rule);

final trackerArchiveControllerProvider = Provider<TrackerArchiveController>((
  ref,
) {
  final trackerRepository = ref.watch(trackerRepositoryProvider);
  final notificationService = ref.watch(reminderNotificationServiceProvider);

  return TrackerArchiveController(
    archiveTrackerItem: trackerRepository.archiveTrackerItem,
    archiveCategory: trackerRepository.archiveCategory,
    cancelReminder: notificationService.cancelReminder,
  );
});

class TrackerArchiveController {
  const TrackerArchiveController({
    required TrackerArchiveOperation archiveTrackerItem,
    required TrackerArchiveOperation archiveCategory,
    required ReminderCancellation cancelReminder,
  }) : _archiveTrackerItem = archiveTrackerItem,
       _archiveCategory = archiveCategory,
       _cancelReminder = cancelReminder;

  final TrackerArchiveOperation _archiveTrackerItem;
  final TrackerArchiveOperation _archiveCategory;
  final ReminderCancellation _cancelReminder;

  Future<void> archiveTrackerItem(String trackerItemId) async {
    final linkedRules = await _archiveTrackerItem(trackerItemId);
    await _cancelAll(linkedRules);
  }

  Future<void> archiveCategory(String categoryId) async {
    final linkedRules = await _archiveCategory(categoryId);
    await _cancelAll(linkedRules);
  }

  Future<void> _cancelAll(List<ReminderRule> rules) async {
    Object? firstError;
    StackTrace? firstStackTrace;

    for (final rule in rules) {
      try {
        await _cancelReminder(rule);
      } catch (error, stackTrace) {
        firstError ??= error;
        firstStackTrace ??= stackTrace;
      }
    }

    final cancellationError = firstError;
    if (cancellationError != null) {
      Error.throwWithStackTrace(cancellationError, firstStackTrace!);
    }
  }
}
