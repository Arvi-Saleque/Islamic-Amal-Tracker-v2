# Backend Phase 9H Reminder Sync Manual Verification Checklist

Date: 2026-06-03

Scope: `reminder_categories`, `reminder_rules`, and post-restore/post-pull alarm rescheduling.

## Preconditions

- Use a real Android device or emulator that supports notification/alarm scheduling.
- Sign in with a Supabase-backed user.
- Confirm the app has notification permission and exact-alarm permission where Android requires it.

## Checklist

1. Create a custom reminder category.
2. Create a custom fixed-time reminder rule that triggers soon.
3. Force push sync.
4. Verify Supabase contains:
   - `reminder_categories` row for the user.
   - `reminder_rules` row for the user.
   - `reminder_rules.category_remote_id` references the cloud `reminder_categories.id`.
   - `reminder_rules.category_local_id` is not used as the cloud relationship.
5. Clear the local database or uninstall/reinstall the app.
6. Sign in again.
7. Run bootstrap restore.
8. Confirm the restored reminder category appears locally.
9. Confirm the restored reminder rule appears locally.
10. Confirm Android alarm/notification diagnostics show the restored active reminder is scheduled.
11. Wait for the trigger time and confirm the notification/alarm fires.
12. Disable the reminder.
13. Force push sync.
14. Clear local data or reinstall again.
15. Sign in and bootstrap restore again.
16. Confirm the disabled reminder appears disabled.
17. Confirm the disabled reminder does not schedule or fire.
18. Delete or soft-delete the reminder.
19. Force push, then pull/restore on another local database.
20. Confirm the deleted reminder cancels any scheduled alarm and does not duplicate scheduled alarms after repeated pull/restore.

## Expected Post-Restore Hooks

- Bootstrap restore calls reminder reconciliation after Drift rows are applied.
- Pull changes for `reminder_categories` or `reminder_rules` call reminder reconciliation after Drift rows are applied.
- Fixed-time reconciliation cancels disabled/deleted rules and schedules active rules.
- Prayer-relative reconciliation cancels the rolling window first and schedules only active prayer-relative rules when prayer settings have a location.
- Android widgets refresh after bootstrap restore and reminder-table pull changes on Android.
