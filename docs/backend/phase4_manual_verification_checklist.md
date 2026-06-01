# Phase 4: Manual Verification Checklist

Since an automated backend test framework (e.g., pgTAP or JS tests) is not currently implemented in this repository, run through this manual checklist to verify the cloud schema and RLS policies using the Supabase CLI and Studio.

## 1. Migration Application
- [ ] Run `supabase db reset` locally (if CLI is installed) to apply all migrations up through `0008` (and the upcoming log migrations).
- [ ] Verify that there are no Postgres syntax or execution errors during the migration pipeline.

## 2. Table Existence & Core Schema
Using Supabase Studio (Table Editor) or `psql`, verify the existence of all 18 Phase 4 tables:
- [ ] **Settings:** `app_settings`, `prayer_time_settings`, `notification_settings`
- [ ] **Definitions:** `tracker_categories`, `tracker_items`, `dhikr_items`, `reading_items`, `reminder_categories`, `reminder_rules`
- [ ] **Daily Logs:** `prayer_logs`, `daily_amal_logs`, `dhikr_logs`, `reading_logs`, `kaza_trackers`, `kaza_logs`, `dua_user_states`, `reflection_logs`
- [ ] **Sync:** `sync_operation_log`

*Check columns:* Ensure every table possesses `id`, `user_id`, `created_at`, `updated_at`, `deleted_at`, `version`, and `source_device_id`.

## 3. Row Level Security (RLS) & Cross-User Isolation
For standard user data tables (e.g., `app_settings`):
- [ ] Log in (or impersonate in Studio) as **User A**.
- [ ] Insert a test row with `user_id = User A UUID`. *Expected: Success*.
- [ ] Attempt to insert a test row with `user_id = User B UUID`. *Expected: Fails due to RLS `WITH CHECK` violation*.
- [ ] Log in as **User B**.
- [ ] Query the table via API. *Expected: Returns 0 rows (User A's row is isolated/invisible)*.
- [ ] Log in as **User A**. Update the row. *Expected: Success*.
- [ ] Log in as **User B**. Attempt to update or delete User A's row via API. *Expected: Fails / Zero rows affected (invisible).*

## 4. Duplicate Unique Constraints
- [ ] **Settings**: Insert a row into `app_settings` for User A. Insert a second row for User A. *Expected: Unique constraint violation on `user_id`.*
- [ ] **Logs (Composite)**: Insert a row into `prayer_logs` for User A on date X for prayer Y. Attempt to insert the exact same data again. *Expected: Composite Unique constraint violation.*

## 5. Idempotency (`sync_operation_log`) Duplicate Operation Test
- [ ] As an admin (service_role), insert an operation into `sync_operation_log` with a random UUID `operation_id = X`, `operation_type = 'upsert'`, and `table_name = 'prayer_logs'`.
- [ ] Attempt to insert the exact same `operation_id = X` again. *Expected: Primary key violation.*
- [ ] As **User A**, attempt to `INSERT` a row into `sync_operation_log`. *Expected: RLS violation (no insert policy exists for authenticated users).*

## 6. Privacy & Reflection Checks
- [ ] Verify `reflection_logs` has strict `user_id = auth.uid()` RLS active.
- [ ] Verify that Supabase API (PostgREST) strictly filters these records so they cannot be anonymously queried.
- [ ] Ensure there are no database-level triggers or full-text search capabilities globally exposing content.
