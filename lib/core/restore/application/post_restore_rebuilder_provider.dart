import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/core/database/database_enums.dart';
import '../../../src/features/home/presentation/providers/home_dashboard_provider.dart';
import '../../../src/features/home/presentation/providers/home_smart_context_provider.dart';
import '../../../src/features/home/presentation/providers/today_dashboard_providers.dart';
import '../../../src/features/prayer/data/prayer_settings_repository.dart';
import '../../../src/features/prayer/data/notifications/prayer_notification_scheduler.dart';
import '../../../src/features/reminders/data/reminder_notification_service.dart';
import '../../../src/features/reminders/data/reminder_repository.dart';
import '../../../src/features/reminders/presentation/providers/reminders_providers.dart';
import '../../../src/features/stats/data/stats_repository_provider.dart';
import '../../../src/features/stats/presentation/stats_screen.dart';
import '../../../src/features/widgets/services/home_widget_update_service.dart';
import '../domain/post_restore_rebuilder.dart';

final postRestoreRebuilderProvider = Provider<PostRestoreRebuilder>((ref) {
  return DefaultPostRestoreRebuilder(
    providerInvalidator: () => _invalidateRestoredTableProviders(ref),
    dashboardRebuilder: () => _rebuildDashboardAndStats(ref),
    habitInsightsRebuilder: null,
    reminderRescheduler: () => _rescheduleFixedTimeReminders(ref),
    prayerAlarmsRescheduler: () => _reschedulePrayerRelativeReminders(ref),
    widgetRefresher: () =>
        ref.read(homeWidgetUpdateServiceProvider).refreshOnly(),
    shouldRefreshWidgets: () => Platform.isAndroid,
  );
});

final class DefaultPostRestoreRebuilder implements PostRestoreRebuilder {
  const DefaultPostRestoreRebuilder({
    FutureOr<void> Function()? providerInvalidator,
    FutureOr<void> Function()? dashboardRebuilder,
    FutureOr<void> Function()? habitInsightsRebuilder,
    FutureOr<void> Function()? reminderRescheduler,
    FutureOr<void> Function()? prayerAlarmsRescheduler,
    FutureOr<void> Function()? widgetRefresher,
    bool Function()? shouldRefreshWidgets,
  }) : _providerInvalidator = providerInvalidator,
       _dashboardRebuilder = dashboardRebuilder,
       _habitInsightsRebuilder = habitInsightsRebuilder,
       _reminderRescheduler = reminderRescheduler,
       _prayerAlarmsRescheduler = prayerAlarmsRescheduler,
       _widgetRefresher = widgetRefresher,
       _shouldRefreshWidgets = shouldRefreshWidgets ?? _defaultWidgetGuard;

  final FutureOr<void> Function()? _providerInvalidator;
  final FutureOr<void> Function()? _dashboardRebuilder;
  final FutureOr<void> Function()? _habitInsightsRebuilder;
  final FutureOr<void> Function()? _reminderRescheduler;
  final FutureOr<void> Function()? _prayerAlarmsRescheduler;
  final FutureOr<void> Function()? _widgetRefresher;
  final bool Function() _shouldRefreshWidgets;

  @override
  Future<PostRestoreRebuildResult> rebuildAfterBootstrapRestore() {
    return rebuildAfterRestore(
      PostRestoreRebuildRequest.fullBootstrapRestore(),
    );
  }

  @override
  Future<PostRestoreRebuildResult> rebuildAfterRestore(
    PostRestoreRebuildRequest request,
  ) async {
    final warnings = <String>[];
    var providerInvalidationDone = false;
    var dashboardRebuilt = false;
    var remindersRescheduled = false;
    var prayerAlarmsRescheduled = false;
    var widgetsRefreshed = false;

    if (request.reloadProviders) {
      providerInvalidationDone = await _runOptional(
        _providerInvalidator,
        warnings,
        missingMessage: 'Provider invalidation hook is unavailable.',
        failurePrefix: 'Provider invalidation failed',
      );
    }

    if (request.rebuildDashboardCache) {
      dashboardRebuilt = await _runOptional(
        _dashboardRebuilder,
        warnings,
        missingMessage: 'Dashboard/stat cache rebuild hook is unavailable.',
        failurePrefix: 'Dashboard/stat cache rebuild failed',
      );
    }

    if (request.rebuildHabitInsights) {
      final rebuilt = await _runOptional(
        _habitInsightsRebuilder,
        warnings,
        missingMessage:
            'Habit insight rebuild hook is unavailable; cache will refresh lazily.',
        failurePrefix: 'Habit insight rebuild failed',
      );
      if (!rebuilt && _habitInsightsRebuilder == null) {
        // Initial Phase 8 does not restore smart insight tables.
      }
    }

    if (request.rescheduleReminders) {
      remindersRescheduled = await _runOptional(
        _reminderRescheduler,
        warnings,
        missingMessage:
            'Reminder reschedule hook is unavailable; reminders were not restored in this phase.',
        failurePrefix: 'Reminder reschedule failed',
      );
    }

    if (request.reschedulePrayerRelativeAlarms) {
      prayerAlarmsRescheduled = await _runOptional(
        _prayerAlarmsRescheduler,
        warnings,
        missingMessage:
            'Prayer alarm reschedule hook is unavailable; prayer alarms were not restored in this phase.',
        failurePrefix: 'Prayer alarm reschedule failed',
      );
    }

    if (request.refreshAndroidWidgets) {
      if (_shouldRefreshWidgets()) {
        widgetsRefreshed = await _runOptional(
          _widgetRefresher,
          warnings,
          missingMessage: 'Widget refresh hook is unavailable.',
          failurePrefix: 'Widget refresh failed',
        );
      } else {
        warnings.add('Android widget refresh skipped on this platform.');
      }
    }

    return PostRestoreRebuildResult(
      dashboardRebuilt: dashboardRebuilt,
      remindersRescheduled: remindersRescheduled,
      prayerAlarmsRescheduled: prayerAlarmsRescheduled,
      widgetsRefreshed: widgetsRefreshed,
      providerInvalidationDone: providerInvalidationDone,
      warnings: warnings,
    );
  }

  Future<bool> _runOptional(
    FutureOr<void> Function()? action,
    List<String> warnings, {
    required String missingMessage,
    required String failurePrefix,
  }) async {
    if (action == null) {
      warnings.add(missingMessage);
      return false;
    }
    try {
      await action();
      return true;
    } catch (error) {
      warnings.add('$failurePrefix: ${_safeWarning(error)}');
      return false;
    }
  }

  static const _supabaseSecretPrefix =
      'sb_'
      'secret_';
  static final _secretRedactionRegex = RegExp(
    r'(eyJ[A-Za-z0-9._-]{16,}|' + _supabaseSecretPrefix + r'[A-Za-z0-9._-]+)',
  );

  String _safeWarning(Object error) {
    final text = error.toString().trim();
    if (text.isEmpty) return 'unknown error';
    const maxLength = 140;
    final redacted = text.replaceAll(_secretRedactionRegex, '<redacted>');
    if (redacted.length <= maxLength) return redacted;
    return '${redacted.substring(0, maxLength)}...';
  }
}

final class NoopPostRestoreRebuilder implements PostRestoreRebuilder {
  const NoopPostRestoreRebuilder();

  @override
  Future<PostRestoreRebuildResult> rebuildAfterBootstrapRestore() async {
    return rebuildAfterRestore(
      PostRestoreRebuildRequest.fullBootstrapRestore(),
    );
  }

  @override
  Future<PostRestoreRebuildResult> rebuildAfterRestore(
    PostRestoreRebuildRequest request,
  ) async {
    return const PostRestoreRebuildResult(
      dashboardRebuilt: false,
      remindersRescheduled: false,
      prayerAlarmsRescheduled: false,
      widgetsRefreshed: false,
      providerInvalidationDone: false,
      warnings: ['No post-restore rebuild hooks are configured.'],
    );
  }
}

Future<void> _invalidateRestoredTableProviders(Ref ref) async {
  ref
    ..invalidate(todayBootstrapProvider)
    ..invalidate(todayPrayerLogsProvider)
    ..invalidate(dailyAmalCategoriesProvider)
    ..invalidate(dhikrCategoriesProvider)
    ..invalidate(readingCategoriesProvider)
    ..invalidate(gunahCategoriesProvider)
    ..invalidate(todayAmalItemsProvider)
    ..invalidate(todayAmalLogsProvider)
    ..invalidate(todayDhikrItemsProvider)
    ..invalidate(todayDhikrLogsProvider)
    ..invalidate(todayReadingItemsProvider)
    ..invalidate(todayReadingLogsProvider)
    ..invalidate(todayReflectionItemsProvider)
    ..invalidate(todayReflectionLogsProvider)
    ..invalidate(homePrayerSummaryProvider)
    ..invalidate(homePrayerHeroProvider)
    ..invalidate(homeAmalSummaryProvider)
    ..invalidate(homeDhikrSummaryProvider)
    ..invalidate(homeOverallProgressProvider)
    ..invalidate(homeStreakProvider)
    ..invalidate(yesterdayProgressProvider)
    ..invalidate(homeSmartContextProvider)
    ..invalidate(statsSnapshotBackfillProvider)
    ..invalidate(statsPeriodProvider)
    ..invalidate(statsDayDetailProvider)
    ..invalidate(prayerTimeSettingsProvider)
    ..invalidate(jumuahTrackingEnabledProvider)
    ..invalidate(allRemindersProvider)
    ..invalidate(activeTrackerItemsProvider)
    ..invalidate(activeRemindersCountProvider)
    ..invalidate(todayRemindersCountProvider)
    ..invalidate(prayerLinkedRemindersCountProvider)
    ..invalidate(customRemindersCountProvider)
    ..invalidate(filteredRemindersProvider)
    ..invalidate(nextReminderProvider)
    ..invalidate(todayReminderOccurrencesProvider)
    ..invalidate(prayerWindowScheduleProvider);
}

Future<void> _rebuildDashboardAndStats(Ref ref) async {
  ref
    ..invalidate(statsSnapshotBackfillProvider)
    ..invalidate(homeStreakProvider)
    ..invalidate(yesterdayProgressProvider);
  await ref.read(statsSnapshotBackfillProvider.future);
}

Future<void> _rescheduleFixedTimeReminders(Ref ref) async {
  final rules = await ref
      .read(reminderRepositoryProvider)
      .getAllRulesForAlarmReconciliation();
  final notificationService = ref.read(reminderNotificationServiceProvider);
  for (final rule in rules) {
    if (rule.scheduleType != ReminderScheduleType.fixedTime.value) continue;
    if (!rule.isEnabled || rule.deletedAt != null) {
      await notificationService.cancelReminder(rule);
      continue;
    }
    await notificationService.scheduleReminder(rule);
  }
}

Future<void> _reschedulePrayerRelativeReminders(Ref ref) async {
  final repository = ref.read(reminderRepositoryProvider);
  final scheduler = ref.read(prayerNotificationSchedulerProvider);
  final rules = await repository
      .getAllPrayerRelativeRulesForAlarmReconciliation();
  for (final rule in rules) {
    await scheduler.cancelPrayerRelativeRuleForDays(rule);
  }

  final settings = await ref.read(prayerTimeSettingsProvider.future);
  if (!settings.hasLocation) return;
  final activeRules = rules
      .where((rule) => rule.isEnabled && rule.deletedAt == null)
      .toList(growable: false);
  if (activeRules.isEmpty) return;
  await scheduler.rescheduleAllPrayerLinked(
    settings: settings,
    prayerRelativeRules: activeRules,
  );
}

bool _defaultWidgetGuard() => Platform.isAndroid;
