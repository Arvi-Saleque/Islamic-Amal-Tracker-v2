# Reminder Real-Device QA Checklist

This document outlines the standard release-testing procedure for reminder and alarm functionality on physical Android devices. Because Android OEMs implement background restrictions differently, simulators and single-device tests are insufficient for release QA.

## A. Test Devices
To ensure broad compatibility, testing should cover:
- [ ] Samsung (OneUI) - Critical for battery optimization rules
- [ ] OnePlus (OxygenOS)
- [ ] Xiaomi/Redmi/Poco (MIUI) - Critical for "Autostart" and lock screen notification permissions
- [ ] Oppo/Vivo/Realme (ColorOS/FuntouchOS)
- [ ] Google Pixel or Emulator (Vanilla Android baseline)

## B. Required Install States
Perform tests under the following conditions:
- [ ] Fresh Install
- [ ] Logged-out (Local usage only)
- [ ] Logged-in (Cloud restore initiated)
- [ ] App explicitly killed (swiped away from recents)
- [ ] App backgrounded (home button pressed)
- [ ] Phone locked and screen off
- [ ] Phone rebooted (to test `ACTION_BOOT_COMPLETED`)
- [ ] Battery Saver / Low Power Mode enabled

## C. Permission Matrix
Verify reminder fallback behavior under different permission states:
- [ ] **Notifications Allowed**: Standard reminders show in system tray.
- [ ] **Notifications Denied**: App should gracefully fall back or prompt user, no crashes.
- [ ] **Exact Alarm Allowed**: `AlarmManager.setExactAndAllowWhileIdle` succeeds.
- [ ] **Exact Alarm Denied**: Should fall back to windowed alarms or notify user in Diagnostics.
- [ ] **Full-Screen Intent Allowed**: Strong alarms can wake the screen.
- [ ] **Full-Screen Intent Denied**: Strong alarms trigger heads-up notifications with high priority.
- [ ] **Battery Optimization**: Test unrestricted vs. restricted.

## D. Standard Reminder Tests
Standard reminders use `flutter_local_notifications` and exact alarms for prayer-relative occurrences.
- [ ] **Schedule Gentle Reminder**: 2 minutes ahead.
- [ ] **Schedule Silent Reminder**: 2 minutes ahead.
- [ ] **Repeated Scheduling**: Edit and save the same reminder multiple times rapidly.
- [ ] **Edit Reminder**: Change time, verify old time doesn't fire.
- [ ] **Disable Reminder**: Verify it does not fire.
- [ ] **Delete Reminder**: Verify it does not fire.
- [ ] **No Duplicate Notifications**: Verify only one system tray item per occurrence.
- [ ] **No Double Sound/Vibration**: Verify the native duplicate fallback guard works.
- [ ] **Silent Integrity**: Verify silent reminders do not vibrate or play sound.

## E. Strong Alarm Tests
Strong alarms use the native `AlarmForegroundService` and `AlarmRingScreen`.
- [ ] **Schedule Strong Alarm**: 2 minutes ahead.
- [ ] **Phone Locked**: Alarm wakes screen and plays full-screen intent.
- [ ] **App Backgrounded**: Alarm plays over other apps.
- [ ] **App Swiped Away**: Alarm service still starts properly.
- [ ] **Dismiss**: Dismissing via notification action stops sound immediately.
- [ ] **Snooze**: Snoozing stops sound and reschedules a new occurrence in 5 minutes.
- [ ] **Dismiss after Snooze**: Does not leave orphaned pending intents.
- [ ] **Repeated Scheduling**: Spamming save overwrites the exact occurrence, no duplicate native alarms.
- [ ] **Multi-day Scheduling**: If supported, check future occurrences aren't overwritten by dismissing today's occurrence.
- [ ] **Sound/Vibration Stops**: Fully terminates when actioned.

## F. Restore / Sync Tests
- [ ] **Create on Device A**: Setup rules.
- [ ] **Sync**: Ensure push to Phase 6 outbox.
- [ ] **Fresh Install on Device B**: Login.
- [ ] **Restore**: Wait for bootstrap to pull rules.
- [ ] **Verify Duplicates**: Duplicate active rules count must be zero.
- [ ] **Verify Pending Alarms**: Native alarms should be rescheduled automatically.
- [ ] **Verify Firing**: Reminders fire once on Device B at correct time.
- [ ] **Disable/Delete**: Removing synced reminder clears the native alarm.

## G. Reboot Tests
- [ ] **Schedule Strong Alarm**: And verify active.
- [ ] **Reboot Phone**: Wait for boot to finish.
- [ ] **Verify Survival**: Check Reminder Reliability diagnostics or `adb shell dumpsys alarm` to ensure the alarm is still pending.
- [ ] **Schedule Standard Reminder**: Reboot.
- [ ] **Verify Reconciliation**: Standard alarms should be restored via `ReminderReconciliationService`.

## H. Failure Logging
If an alarm fails to fire, log the following in the bug tracker:
1. **Device Model** (e.g., Samsung S23 Ultra)
2. **Android Version** (e.g., API 34)
3. **App Version / Build Number**
4. **Permission States** (Notification, Exact Alarm, Full Screen, Battery)
5. **Reminder Type** (Gentle, Silent, Strong, Prayer-relative)
6. **Expected vs Actual Result**
7. **Diagnostic Screenshot**: Capture the "Reminder Alarm Diagnostics" screen showing Pending Alarms and Rule States.
8. **Video / Logs**: If `adb logcat` is available.
