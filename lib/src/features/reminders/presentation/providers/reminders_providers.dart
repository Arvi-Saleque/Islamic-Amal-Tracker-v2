import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/database_provider.dart';
import '../../data/reminder_notification_service.dart';
import '../../data/reminder_repository.dart';
import '../../data/reminder_category_repository.dart';

final activeTrackerItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(
    db.trackerItems,
  )..where((t) => t.isArchived.equals(false))).watch();
});

final activeDuaEntriesProvider = StreamProvider<List<DuaEntry>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.duaEntries).watch();
});

final allRemindersProvider = StreamProvider<List<ReminderRule>>((ref) {
  return ref.watch(reminderRepositoryProvider).watchEnabledRules();
});

final notificationPermissionProvider =
    NotifierProvider<NotificationPermissionNotifier, bool>(
      NotificationPermissionNotifier.new,
    );

class NotificationPermissionNotifier extends Notifier<bool> {
  @override
  bool build() {
    Future.microtask(_init);
    return true;
  }

  Future<void> _init() async {
    final service = ref.read(reminderNotificationServiceProvider);
    state = await service.checkNotificationPermission();
  }

  Future<void> requestPermission() async {
    final service = ref.read(reminderNotificationServiceProvider);
    state = await service.requestNotificationPermission();
  }
}

final activeRemindersCountProvider = Provider<int>((ref) {
  final rules = ref.watch(allRemindersProvider).asData?.value ?? [];
  return rules.where((r) => r.isEnabled).length;
});

final todayRemindersCountProvider = Provider<int>((ref) {
  final rules = ref.watch(allRemindersProvider).asData?.value ?? [];
  final today = DateTime.now().weekday;
  return rules
      .where(
        (r) =>
            r.isEnabled &&
            (r.daysOfWeek == null ||
                r.daysOfWeek!.isEmpty ||
                decodeReminderDaysOfWeek(r.daysOfWeek).contains(today)),
      )
      .length;
});

final prayerLinkedRemindersCountProvider = Provider<int>((ref) {
  final rules = ref.watch(allRemindersProvider).asData?.value ?? [];
  return rules
      .where(
        (r) =>
            r.isEnabled &&
            (r.scheduleType == ReminderScheduleType.beforePrayer.value ||
                r.scheduleType == ReminderScheduleType.afterPrayer.value),
      )
      .length;
});

final customRemindersCountProvider = Provider<int>((ref) {
  final rules = ref.watch(allRemindersProvider).asData?.value ?? [];
  return rules
      .where(
        (r) => r.isEnabled && r.targetType == ReminderTargetType.custom.value,
      )
      .length;
});

enum RemindersFilter { all, tracker, prayer, dua, custom, today }

final remindersFilterProvider =
    NotifierProvider<RemindersFilterNotifier, RemindersFilter>(
      RemindersFilterNotifier.new,
    );

class RemindersFilterNotifier extends Notifier<RemindersFilter> {
  @override
  RemindersFilter build() => RemindersFilter.all;

  void setFilter(RemindersFilter filter) {
    state = filter;
  }
}

final reminderCategoriesProvider = StreamProvider<List<ReminderCategory>>((
  ref,
) {
  final repo = ref.watch(reminderCategoryRepositoryProvider);
  return repo.watchReminderCategories();
});

final reminderCategoriesBootstrapProvider = FutureProvider<void>((ref) async {
  final repo = ref.watch(reminderCategoryRepositoryProvider);
  await repo.ensureDefaultReminderCategories();
});

final filteredRemindersProvider = Provider<List<ReminderRule>>((ref) {
  final all = ref.watch(allRemindersProvider).asData?.value ?? [];
  final filter = ref.watch(remindersFilterProvider);
  final today = DateTime.now().weekday;

  return all.where((rule) {
    if (!rule.isEnabled) return false;

    switch (filter) {
      case RemindersFilter.all:
        return true;
      case RemindersFilter.tracker:
        return rule.targetType == ReminderTargetType.trackerItem.value;
      case RemindersFilter.prayer:
        return rule.targetType == ReminderTargetType.prayer.value;
      case RemindersFilter.dua:
        return rule.targetType == ReminderTargetType.duaEntry.value;
      case RemindersFilter.custom:
        return rule.targetType == ReminderTargetType.custom.value;
      case RemindersFilter.today:
        return rule.daysOfWeek == null ||
            rule.daysOfWeek!.isEmpty ||
            decodeReminderDaysOfWeek(rule.daysOfWeek).contains(today);
    }
  }).toList();
});

final nextReminderProvider = Provider<ReminderRule?>((ref) {
  final rules = ref.watch(allRemindersProvider).asData?.value ?? [];
  final activeRules = rules.where((r) => r.isEnabled).toList();
  if (activeRules.isEmpty) return null;
  // A robust "next reminder" would need full timezone and prayer time parsing.
  // For the UI placeholder, we just take the first active one, prioritizing those for today.
  final today = DateTime.now().weekday;
  final todayRules = activeRules
      .where(
        (r) =>
            r.daysOfWeek == null ||
            r.daysOfWeek!.isEmpty ||
            decodeReminderDaysOfWeek(r.daysOfWeek).contains(today),
      )
      .toList();
  if (todayRules.isNotEmpty) {
    return todayRules.first;
  }
  return activeRules.first;
});
