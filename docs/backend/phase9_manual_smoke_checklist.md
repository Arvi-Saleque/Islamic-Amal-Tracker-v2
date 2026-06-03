# Backend Phase 9 Manual Smoke Checklist

Date: 2026-06-03

Purpose: verify that important user-owned feature data can be written locally, pushed to Supabase, cleared locally, restored into Drift, and then read by the app UI from Drift only.

Before each scenario:

- Use a test Supabase user.
- Confirm the app is authenticated and has a registered `deviceId`.
- Start from an empty or known local Drift database when testing restore.
- After push, inspect Supabase rows using the authenticated user's `user_id`.
- After restore, confirm data appears in the normal app screens without direct Supabase reads.

## 1. Settings

- Change theme.
- Change locale.
- Change a notification-related setting that is stored in `app_settings`.
- Force push.
- Verify Supabase `app_settings` has one row per changed key.
- Clear local DB or reinstall.
- Login and run bootstrap restore.
- Confirm theme, locale, and notification setting return.

## 2. Tracker / Amal

- Create a custom tracker category.
- Create a custom daily amal item in that category.
- Mark the amal done today.
- Force push.
- Verify Supabase has `tracker_categories`, `tracker_items`, and `daily_amal_logs`.
- Confirm the daily log uses `tracker_item_remote_id`, not a local integer id.
- Clear local DB or reinstall.
- Login and restore.
- Confirm the category, item, and today's completion return.

## 3. Prayer

- Mark multiple prayer states for one or more dates.
- Force push.
- Verify Supabase `prayer_logs` rows use `user_id`, `local_date`, and `prayer_key`.
- Clear local DB or reinstall.
- Login and restore.
- Confirm prayer history returns.
- Confirm no duplicate prayer rows for the same date/prayer.

## 4. Dhikr

- Create a custom dhikr item.
- Increment count several times offline.
- Force push.
- Verify Supabase final count in `dhikr_logs`.
- Retry/force push again if possible.
- Confirm the count does not double.
- Clear local DB or reinstall.
- Login and restore.
- Confirm the dhikr item and count return.

## 5. Reading

- Create a custom reading item.
- Add reading progress.
- Force push.
- Verify Supabase `reading_logs` uses `tracker_item_remote_id`.
- Clear local DB or reinstall.
- Login and restore.
- Confirm the reading item and progress return.

## 6. Kaza

- Update a kaza tracker total.
- Add or update a kaza log.
- Force push.
- Verify Supabase `kaza_trackers` and `kaza_logs`.
- Clear local DB or reinstall.
- Login and restore.
- Confirm totals and history return.

## 7. Reminder

- Create a fixed-time custom reminder that triggers soon.
- Force push.
- Verify Supabase `reminder_categories` and `reminder_rules`.
- Clear local DB or reinstall.
- Login and run bootstrap restore.
- Confirm the reminder rule appears.
- Confirm Android alarm/local notification is scheduled again.
- Wait for the trigger and confirm it fires.
- Disable the reminder.
- Force push.
- Clear local DB or reinstall and restore again.
- Confirm disabled reminder is restored as disabled and does not trigger.

## 8. Dua

- Favorite or mark a dua as read.
- Force push.
- Verify Supabase `dua_user_states` changed for that stable dua id.
- Confirm global dua content itself was not uploaded per user.
- Clear local DB or reinstall.
- Login and restore.
- Confirm favorite/read state returns.

## 9. Reflection

Reflection logs are security-approved in the audit, but they are not enabled in live Phase 9 push/pull/bootstrap allowlists yet.

- When reflection sync is enabled, create a private reflection.
- Force push.
- Verify the row is user-owned and protected by RLS.
- Confirm logs, diagnostics, rejected operation messages, and test output do not expose private content.
- Clear local DB or reinstall.
- Login and restore.
- Confirm the reflection returns only through local Drift/UI.
