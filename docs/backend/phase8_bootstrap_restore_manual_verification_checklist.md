# Phase 8.13: Bootstrap Restore Manual Verification Checklist

This checklist verifies the implemented Phase 8 bootstrap restore scope only:

- `app_settings`
- `tracker_categories`
- `tracker_items`

Do not use this checklist as evidence that prayer, amal, dhikr, reading, reflection, kaza, reminder, dua, or other tables restore correctly. Those tables are out of the current Phase 8 bootstrap scope unless they are separately implemented and tested.

## Preconditions

- [ ] Use a test Supabase project/account.
- [ ] Confirm migrations through Phase 8 bootstrap restore are applied.
- [ ] Confirm the app is running a debug build so Sync Diagnostics are available.
- [ ] Confirm the device has a clean test path available, including uninstall/reinstall.
- [ ] Confirm Supabase Studio or SQL access is available to inspect rows for the signed-in user.
- [ ] Before starting Test A, confirm debug Sync Diagnostics has no unrelated pending outbox rows. If `prayer_logs`, `reminder_rules`, or other out-of-scope tables are already pending, record that separately because they are not part of the current Phase 8 bootstrap scope.

## Test A - Fresh Restore, Initial Scope

Steps:

- [ ] Sign in.
- [ ] Create tracker category: `Phase 8 Restore Category`.
- [ ] Create tracker item: `Phase 8 Restore Item`.
- [ ] Open debug Sync Diagnostics and run `Force Push`.
- [ ] Confirm rows exist in Supabase:
  - [ ] `tracker_categories` contains `Phase 8 Restore Category` for the signed-in user.
  - [ ] `tracker_items` contains `Phase 8 Restore Item` for the signed-in user.
  - [ ] The item references the category by the expected cloud relationship fields.
- [ ] Uninstall the app.
- [ ] Reinstall the app.
- [ ] Sign in with the same account.

Expected:

- [ ] Category is visible in the app.
- [ ] Item is visible in the app.
- [ ] No duplicate category rows are visible locally.
- [ ] No duplicate item rows are visible locally.
- [ ] Pending outbox count remains `0`.
- [ ] `last_full_restore_at` is set.
- [ ] `last_pull_cursor` is set.
- [ ] Bootstrap table counts are shown for:
  - [ ] `app_settings`
  - [ ] `tracker_categories`
  - [ ] `tracker_items`

## Test B - No Duplicate After App Restart

Steps:

- [ ] Complete Test A.
- [ ] Force close the app.
- [ ] Reopen the app.
- [ ] Open debug Sync Diagnostics and run `Force Pull`.

Expected:

- [ ] No duplicate `Phase 8 Restore Category`.
- [ ] No duplicate `Phase 8 Restore Item`.
- [ ] Same category `remoteId` is used before and after restart.
- [ ] Same item `remoteId` is used before and after restart.
- [ ] Pending outbox count remains `0`.

## Test C - Bootstrap Not Repeated

Steps:

- [ ] Complete Test A.
- [ ] Restart the app.
- [ ] Open debug Sync Diagnostics.

Expected:

- [ ] Normal pull runs or is eligible to run.
- [ ] Bootstrap restore does not run again automatically.
- [ ] `last_full_restore_at` remains the prior successful restore timestamp.
- [ ] `last_pull_cursor` remains present.
- [ ] Bootstrap status/diagnostic state does not show a new full restore unless explicitly forced on a fresh database.

## Test D - Different User Protection

Steps:

- [ ] Restore User A data by completing Test A.
- [ ] Sign out.
- [ ] Sign in as User B without clearing local app data.

Expected:

- [ ] App does not silently clear User A local data.
- [ ] App does not silently merge User A local data into User B.
- [ ] Diagnostic state shows `differentUserLocalDataExists` or an equivalent controlled blocked state.
- [ ] Bootstrap restore does not run for User B over existing User A data.
- [ ] Pending outbox and local data are left intact for the account-switch/reset flow.

## Test E - Offline After Reinstall

Steps:

- [ ] Reinstall the app.
- [ ] Sign in or restore an existing Supabase session if possible.
- [ ] Disable internet before bootstrap restore can complete.
- [ ] Reopen the app with internet still disabled.
- [ ] Re-enable internet.

Expected:

- [ ] App does not crash.
- [ ] App does not block indefinitely on a full-screen loading state.
- [ ] Restore remains pending while offline.
- [ ] Restore retries when internet returns.
- [ ] Successful retry sets `last_full_restore_at`.
- [ ] Successful retry sets `last_pull_cursor`.
- [ ] Pending outbox count remains `0` after successful restore.

## Developer Diagnostics Checks

Open debug Sync Diagnostics after successful restore and verify:

- [ ] Current user ID exists.
- [ ] Device ID exists.
- [ ] Last full restore at exists.
- [ ] Current `last_pull_cursor` exists: `yes`.
- [ ] Pending outbox count is `0`.
- [ ] Conflict count is `0`.
- [ ] Last bootstrap table counts are shown:
  - [ ] `app_settings`
  - [ ] `tracker_categories`
  - [ ] `tracker_items`
- [ ] Last bootstrap restore error is empty or `None` after a successful restore.
- [ ] Export Restore Diagnostics does not include auth tokens or full table payloads.

## Out-of-Scope Tables For This Checklist

The following tables must not be marked verified by this Phase 8.13 checklist:

- prayer logs/settings beyond any generic app settings row
- daily amal logs
- dhikr logs
- reading logs
- reflection/gunah/private notes
- kaza trackers/logs
- reminder categories/rules
- dua user states
- widgets or caches except as indirect post-restore refresh behavior

## Result Recording

- [ ] Test A result:
- [ ] Test B result:
- [ ] Test C result:
- [ ] Test D result:
- [ ] Test E result:
- [ ] Device/OS:
- [ ] App build/version:
- [ ] Supabase project/environment:
- [ ] Tester:
- [ ] Date:

Phase 8 should not be marked complete from this document alone. Completion requires running these manual tests on a real install/reinstall path and recording the results above.

## Manual Run Notes

### Test A Attempt 1 - 2026-06-03

Observed:

- User signed in.
- Created `Phase 8 Restore Category`.
- Created `Phase 8 Restore Item`.
- Supabase rows were confirmed to exist.
- After uninstall/reinstall and signing in with the same account, the category and item appeared automatically without pressing Force Pull.

Diagnostics screenshot after the run showed:

- `last_full_restore_at`: `Never`
- `last_pull_cursor`: present (`68`)
- Last bootstrap restore status: `normalPullRan`
- Last restore eligibility: `sameUserNeedsNormalPull`
- Bootstrap table counts:
  - `app_settings`: `0`
  - `tracker_categories`: `0`
  - `tracker_items`: `0`
- Total pending outbox: `10`
- Pending tables included:
  - `app_settings (2)`
  - `prayer_logs (6)`
  - `reminder_rules (2)`
- Conflict count: `0`

Interpretation:

- The visible data return worked, and Supabase contained the expected rows.
- This does not yet prove Phase 8 bootstrap restore ran, because `last_full_restore_at` was not set and bootstrap table counts stayed `0`.
- The diagnostic state indicates the app treated the local database as same-user-with-cursor and ran normal pull (`sameUserNeedsNormalPull` / `normalPullRan`).
- The local database was not in the expected fresh-bootstrap diagnostic state for Test A.
- The Force Push rejection/partial acceptance needs separate investigation. The pending outbox included `prayer_logs` and `reminder_rules`, which are outside the current Phase 8 bootstrap scope and should not be used as evidence for or against bootstrap restore of the three supported tables.

Next verification step:

- Repeat Test A from a guaranteed fresh local database:
  - Clear app storage before uninstall, or use a clean install path that does not restore Android app data from backup.
  - Confirm debug diagnostics before sign-in does not already show `current_user_id`, `last_pull_cursor`, or pending outbox rows.
  - After sign-in, confirm `last_full_restore_at` is set, `last_pull_cursor` is set, and bootstrap table counts are non-zero for restored supported tables.
