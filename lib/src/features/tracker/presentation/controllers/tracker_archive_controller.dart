import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../prayer/data/prayer_notification_scheduler.dart';
import '../../../reminders/data/reminder_notification_service.dart';
import '../../../reminders/data/today_reminder_occurrences.dart';
import '../../data/tracker_repository.dart';

typedef TrackerArchiveOperation =
    Future<List<ReminderRule>> Function(String id);
typedef ReminderCancellation = Future<void> Function(ReminderRule rule);

final trackerArchiveControllerProvider = Provider<TrackerArchiveController>((
  ref,
) {
  final trackerRepository = ref.watch(trackerRepositoryProvider);
  final notificationService = ref.watch(reminderNotificationServiceProvider);
  final prayerScheduler = ref.watch(prayerNotificationSchedulerProvider);

  return TrackerArchiveController(
    archiveTrackerItem: trackerRepository.archiveTrackerItem,
    archiveCategory: trackerRepository.archiveCategory,
    cancelReminder: notificationService.cancelReminder,
    cancelPrayerRelativeReminder: (rule) =>
        prayerScheduler.cancelPrayerRelativeRuleForDays(rule),
  );
});

class TrackerArchiveController {
  const TrackerArchiveController({
    required TrackerArchiveOperation archiveTrackerItem,
    required TrackerArchiveOperation archiveCategory,
    required ReminderCancellation cancelReminder,
    required ReminderCancellation cancelPrayerRelativeReminder,
  }) : _archiveTrackerItem = archiveTrackerItem,
       _archiveCategory = archiveCategory,
       _cancelReminder = cancelReminder,
       _cancelPrayerRelativeReminder = cancelPrayerRelativeReminder;

  final TrackerArchiveOperation _archiveTrackerItem;
  final TrackerArchiveOperation _archiveCategory;

  /// Cancels fixed-time notifications and every strong-alarm occurrence.
  final ReminderCancellation _cancelReminder;

  /// Cancels the rolling-window notifications of a prayer-relative rule,
  /// which use per-day ids that [_cancelReminder] does not know about.
  final ReminderCancellation _cancelPrayerRelativeReminder;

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
      if (!isPrayerRelativeReminderRule(rule)) continue;
      try {
        await _cancelPrayerRelativeReminder(rule);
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
