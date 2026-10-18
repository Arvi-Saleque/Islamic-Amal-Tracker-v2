# Detailed Reminder Logic Implementation Report

This document details how the reminder logic and synchronization were implemented, including the recent architectural hardening during Phase 9 sync.

## 1. Overview of the Reminder Architecture

The reminder system follows an offline-first architecture powered by SQLite and Supabase synchronization, bridging heavily into native Android APIs for deterministic scheduling. The core responsibilities are split between:
1. **Data Layer**: `ReminderRepository` manages the local SQLite storage.
2. **Synchronization Layer**: `AppSyncService` handles syncing local SQLite data with Supabase.
3. **Logic & Translation**: `ReminderReconciliationService` interprets local database states into actionable schedule rules.
4. **Native Scheduling**: `NativeAlarmScheduler.kt` and `StandardReminderReceiver.kt` schedule precise device-level alarms and notification fallback.

## 2. Core Components and Code Snippets

### A. Database and Sync Models
All reminders are stored using the `ReminderRule` and `ReminderCategory` tables.

*   `ReminderRule` defines the what, when, and how (e.g. category, target entity, timing, delivery mode).
*   During Phase 9 sync hardening, duplicate collision resolution was added. If multiple rows representing the exact same semantic rule arrive from Supabase, the repository merges them, keeping the "active" or most recently modified one, and marking the non-canonical ones as deleted (tombstone).

```dart
// Duplicate Resolution during Sync (ReminderRepository)
Future<void> resolveDuplicateRules(String canonicalId, List<String> duplicateIds) async {
  await db.transaction(() async {
    // Keep canonicalId active.
    // Soft-delete duplicateIds (is_deleted = 1, updated_at = now).
  });
}
```

### B. The Reconciliation Engine
`ReminderReconciliationService` bridges the gap between raw data and the OS alarm manager. After any database mutation (or sync push/pull), the `syncAlarmsWithDatabase()` method is called.

**Logic flow:**
1. Fetch all currently active rules from the local DB.
2. Fetch all currently scheduled alarms from the Native Alarm Manager.
3. Calculate the delta (which rules are new? which exist but are disabled? which were deleted?).
4. Dispatch `schedule` and `cancel` requests via Method Channels to Android.

### C. Native Android Scheduling
Once Dart resolves that a rule needs scheduling, it invokes a Method Channel. The logic is divided based on the `deliveryMode` (`Standard` vs `Strong`).

**Strong Alarms (Full Screen Wake)**:
Strong alarms use `AlarmManager.setAlarmClock()`, which signals the OS that a highly visible user-facing alarm is set. This bypasses Doze mode entirely and draws an alarm icon in the status bar.

```kotlin
// NativeAlarmScheduler.kt
val info = AlarmManager.AlarmClockInfo(triggerAtMillis, showIntent)
alarmManager.setAlarmClock(info, pendingIntent)
```

**Standard Alarms (Silent / Gentle / Notifications)**:
For non-intrusive reminders, the app avoids `setAlarmClock()` to prevent showing a persistent alarm icon in the user's status bar. Instead, it relies on `setExactAndAllowWhileIdle()`. 
*Note: In the recent cleanup, `USE_EXACT_ALARM` was removed from the manifest due to Google Play policies. Standard exact alarms use `SCHEDULE_EXACT_ALARM` (which the user can revoke), with passive UI guidance to instruct the user if exact scheduling fails.*

```kotlin
// NativeAlarmScheduler.kt
if (alarmManager.canScheduleExactAlarms()) {
    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
} else {
    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
}
```

## 3. Handling Missed/Background Events

When a reminder triggers, the `StandardReminderReceiver.kt` wakes the app in the background. It persists the event into a `NativeReminderEventStore` (backed by SharedPreferences) before invoking the Dart callback.

If the user interacts with the notification (e.g., clicks "Snooze" or "Dismiss") while the Dart engine is completely dead, Android writes the action into a JSON Lines file (`pending_reminder_actions.jsonl`). When the app is launched next, Dart reads this file and processes the actions sequentially.

```dart
// Processing pending offline actions upon App start
final pendingJsonData = await nativeChannel.invokeMethod('getPendingReminderActions');
for (final action in pendingJsonData) {
   // Mark rule as snoozed/dismissed in SQLite
   // Reschedule next occurrence
}
```

## 4. Diagnostics and Timing (QA)
To ensure the complex alarm logic works accurately across various OEM devices (Samsung, Xiaomi, etc. notorious for killing background alarms), a `ReminderReliabilityService` evaluates system health:
- Are exact alarms allowed?
- Is battery optimization ignored?
- Are the required notification channels set to High Importance?

Recent additions added **Precise Timing Diagnostics**. QA testers can press "Test Gentle Reminder", which records the exact requested time and expected trigger time into `SharedPreferences`. A periodic UI timer in `ReminderTestTimingCard` polls the native alarm system's last fired time to calculate the exact drift in milliseconds, proving the background scheduling reliability.
