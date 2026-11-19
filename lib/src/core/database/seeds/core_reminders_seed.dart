part of 'app_database_seed.dart';

extension CoreRemindersSeed on AppDatabase {
  Future<void> _seedCoreReminders() async {
    final now = DateTime.now();

    final coreReminders = [
      // 1. Fajr: 30 minutes after Fajr start
      ReminderRulesCompanion.insert(
        id: 'core_prayer_fajr',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'fajr',
        title: 'Fajr Prayer', // Fallback
        titleKey: const Value('core_reminder_fajr'),
        scheduleType: const Value(
          'after_prayer_start',
        ), // ReminderScheduleType.afterPrayerStart.value
        prayerName: const Value('fajr'),
        offsetMinutes: const Value(30),
        isCore: const Value(true),
        canDisable: const Value(false),
        isEnabled: const Value(true),
        deliveryMode: Value(DeliveryMode.gentleFullScreen.value),
        syncStatus: const Value(SyncRecordStatuses.localOnly),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      // 2. Dhuhr: 30 minutes after its start (a fixed 1:00 PM before
      // 2026-11-18; a sister's awal comes from JamaahCoreReminders).
      ReminderRulesCompanion.insert(
        id: 'core_prayer_dhuhr',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'dhuhr',
        title: 'Dhuhr Prayer',
        titleKey: const Value('core_reminder_dhuhr'),
        scheduleType: const Value('after_prayer_start'),
        prayerName: const Value('dhuhr'),
        offsetMinutes: const Value(30),
        isCore: const Value(true),
        canDisable: const Value(false),
        isEnabled: const Value(true),
        deliveryMode: Value(DeliveryMode.gentleFullScreen.value),
        syncStatus: const Value(SyncRecordStatuses.localOnly),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      // 3. Asr: 30 minutes after Asr start
      ReminderRulesCompanion.insert(
        id: 'core_prayer_asr',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'asr',
        title: 'Asr Prayer',
        titleKey: const Value('core_reminder_asr'),
        scheduleType: const Value('after_prayer_start'),
        prayerName: const Value('asr'),
        offsetMinutes: const Value(30),
        isCore: const Value(true),
        canDisable: const Value(false),
        isEnabled: const Value(true),
        deliveryMode: Value(DeliveryMode.gentleFullScreen.value),
        syncStatus: const Value(SyncRecordStatuses.localOnly),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      // 4. Maghrib: 5 minutes after Maghrib start
      ReminderRulesCompanion.insert(
        id: 'core_prayer_maghrib',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'maghrib',
        title: 'Maghrib Prayer',
        titleKey: const Value('core_reminder_maghrib'),
        scheduleType: const Value('after_prayer_start'),
        prayerName: const Value('maghrib'),
        offsetMinutes: const Value(5),
        isCore: const Value(true),
        canDisable: const Value(false),
        isEnabled: const Value(true),
        deliveryMode: Value(DeliveryMode.gentleFullScreen.value),
        syncStatus: const Value(SyncRecordStatuses.localOnly),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      // 5. Isha: 30 minutes after Isha start
      ReminderRulesCompanion.insert(
        id: 'core_prayer_isha',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'isha',
        title: 'Isha Prayer',
        titleKey: const Value('core_reminder_isha'),
        scheduleType: const Value('after_prayer_start'),
        prayerName: const Value('isha'),
        offsetMinutes: const Value(30),
        isCore: const Value(true),
        canDisable: const Value(false),
        isEnabled: const Value(true),
        deliveryMode: Value(DeliveryMode.gentleFullScreen.value),
        syncStatus: const Value(SyncRecordStatuses.localOnly),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      // 6. Morning Azkar: 30 minutes before sunrise
      ReminderRulesCompanion.insert(
        id: 'core_azkar_morning',
        targetType: ReminderTargetType.custom.value,
        targetId: 'morning_azkar',
        title: 'Morning Azkar',
        titleKey: const Value('core_reminder_morning_azkar'),
        scheduleType: const Value('before_prayer_start'),
        prayerName: const Value(
          'sunrise',
        ), // We will handle 'sunrise' in the scheduler
        offsetMinutes: const Value(30),
        isCore: const Value(true),
        canDisable: const Value(false),
        isEnabled: const Value(true),
        deliveryMode: Value(DeliveryMode.silentNotification.value),
        syncStatus: const Value(SyncRecordStatuses.localOnly),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      // 7. Evening Dhikr: 25 minutes after Maghrib start (20 after the
      // Maghrib reminder; 30 before 2026-11-18)
      ReminderRulesCompanion.insert(
        id: 'core_azkar_evening',
        targetType: ReminderTargetType.custom.value,
        targetId: 'evening_azkar',
        title: 'Evening Dhikr',
        titleKey: const Value('core_reminder_evening_azkar'),
        scheduleType: const Value('after_prayer_start'),
        prayerName: const Value('maghrib'),
        offsetMinutes: const Value(25),
        isCore: const Value(true),
        canDisable: const Value(false),
        isEnabled: const Value(true),
        deliveryMode: Value(DeliveryMode.silentNotification.value),
        syncStatus: const Value(SyncRecordStatuses.localOnly),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      // 8. Night Amal Completion: fixed 10:00 PM
      ReminderRulesCompanion.insert(
        id: 'core_night_amal',
        targetType: ReminderTargetType.custom.value,
        targetId: 'night_amal',
        title: 'Night Amal Tracker',
        titleKey: const Value('core_reminder_night_amal'),
        scheduleType: const Value('fixed_time'),
        fixedTimeMinutes: const Value(22 * 60), // 10:00 PM
        isCore: const Value(true),
        canDisable: const Value(false),
        isEnabled: const Value(true),
        deliveryMode: Value(DeliveryMode.silentNotification.value),
        syncStatus: const Value(SyncRecordStatuses.localOnly),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    ];

    await batch((batch) {
      batch.insertAll(
        reminderRules,
        coreReminders,
        mode: InsertMode
            .insertOrIgnore, // Prevent duplicates on subsequent startups
      );
    });
  }
}
