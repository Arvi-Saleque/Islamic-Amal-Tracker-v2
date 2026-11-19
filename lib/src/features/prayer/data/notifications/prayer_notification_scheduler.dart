import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/localization/background_l10n_loader.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/sync/sync_metadata_dao.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../reminders/data/reminder_repository.dart';
import '../../../reminders/data/notification_budget.dart';
import '../../../reminders/data/notification_platform_settings.dart';
import '../../../reminders/data/reminder_message_text.dart';
import '../../../reminders/data/reminder_notification_service.dart';
import '../../../reminders/data/reminder_snooze_utils.dart';
import '../excused_period_store.dart';
import '../prayer_settings_repository.dart';
import '../jamaah_settings_repository.dart';
import '../prayer_time_anchor.dart';
import '../prayer_time_models.dart';
import '../prayer_time_service.dart';
import '../prayer_time_zone.dart';

part 'prayer_notification_payload.dart';
part 'prayer_notification_time_resolver.dart';
part 'prayer_notification_message_builder.dart';
part 'prayer_notification_window.dart';
part 'prayer_notification_reschedule_service.dart';

final prayerNotificationSchedulerProvider =
    Provider<PrayerNotificationScheduler>((ref) {
      return PrayerNotificationScheduler(
        database: ref.read(appDatabaseProvider),
        notificationService: ref.read(reminderNotificationServiceProvider),
      );
    });

/// Watches prayer settings + prayer-relative rules and triggers the rolling
/// window scheduler whenever settings are available.
final prayerWindowScheduleProvider = FutureProvider.autoDispose<void>((
  ref,
) async {
  final settings = await ref.watch(prayerTimeSettingsProvider.future);
  if (!settings.hasLocation) return;

  final scheduler = ref.read(prayerNotificationSchedulerProvider);
  final rules = await ref
      .read(reminderRepositoryProvider)
      .getPrayerRelativeRules();

  await scheduler.scheduleIfNeeded(
    settings: settings,
    prayerRelativeRules: rules,
  );
});

/// Schedules the rolling 7-day window of prayer-time notifications.
///
/// Handles three kinds of notifications:
/// - Default prayer notifications (fired a few minutes after each prayer).
/// - Default dhikr reminders (morning = Fajr+30, evening = Maghrib+30).
/// - User-configured prayer-relative reminder rules.
class PrayerNotificationScheduler {
  PrayerNotificationScheduler({
    required AppDatabase database,
    required ReminderNotificationService notificationService,
    PrayerTimesCalculator? prayerTimesCalculator,
  }) : _database = database,
       _calculateTimes = prayerTimesCalculator ?? calculatePrayerTimes,
       _notificationService = notificationService,
       _plugin = notificationService.plugin;

  final AppDatabase _database;

  /// Prayer times come from the same on-device calculation the screens use,
  /// so reminders are scheduled correctly offline and always match the UI.
  final PrayerTimesCalculator _calculateTimes;
  final ReminderNotificationService _notificationService;
  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  /// How many days ahead prayer-linked reminders are scheduled: the whole
  /// window on Android; on iOS as many days as its 64 pending notifications
  /// hold next to the other reminders (see notification_budget.dart).
  Future<int> _windowDays() async {
    if (!limitsPendingNotifications) return prayerRelativeScheduleWindowDays;
    try {
      final rules = await (_database.select(
        _database.reminderRules,
      )..where((r) => r.isEnabled.equals(true))).get();
      final perDay = rules
          .where(
            (rule) =>
                rule.deletedAt == null &&
                rule.scheduleType != ReminderScheduleType.fixedTime.value,
          )
          .length;
      return iosPrayerWindowDays(
        rulesPerDay: perDay,
        repeatingReminders: await _notificationService
            .repeatingReminderNotificationCount(),
        maxDays: prayerRelativeScheduleWindowDays,
      );
    } catch (error) {
      debugPrint('Prayer window length fell back to 3 days: $error');
      return 3;
    }
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await _notificationService.initialize();
    tz_data.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    _initialized = true;
  }
}
