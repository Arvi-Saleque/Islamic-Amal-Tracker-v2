# Phase 4: Manual Verification Checklist

Since an automated backend test framework (e.g., pgTAP or JS tests) is not currently implemented in this repository, run through this manual checklist to verify the cloud schema and RLS policies using the Supabase CLI and Studio.

## 1. Migration Application
- [ ] Run `supabase db reset` locally to apply all migrations up through `0013`.
- [ ] Verify that there are no Postgres syntax or execution errors during the migration pipeline.

## 2. Table Existence & Corrected Schema
Using Supabase Studio (Table Editor) or `psql`, verify the existence of all Phase 4 tables and their corrected columns:
- [ ] **Settings:** `app_settings` (Verify `key` and `value` exist. Traditional structured columns are legacy/optional.)
- [ ] **Definitions:** `tracker_categories`, `tracker_items` (Verify `category_local_id` and `category_remote_id` exist), `reminder_categories`, `reminder_rules` (Verify `category_local_id` and `category_remote_id` exist).
- [ ] **Daily Logs:** `prayer_logs`, `daily_amal_logs`, `dhikr_logs` (Verify `tracker_item_local_id` and `tracker_item_remote_id` exist), `reading_logs`, `kaza_trackers`, `kaza_logs`, `dua_user_states`, `reflection_logs`.
- [ ] **Sync:** `sync_operation_log`

*Check columns:* Ensure every table possesses `id`, `user_id`, `created_at`, `updated_at`, `deleted_at`, `version`, and `source_device_id`.

## 3. Row Level Security (RLS) & Cross-User Isolation
For standard user data tables (e.g., `app_settings` or `prayer_logs`):
- [ ] Log in (or impersonate in Studio) as **User A**.
- [ ] Insert a test row with `user_id = User A UUID`. *Expected: Success*.
- [ ] Attempt to insert a test row with `user_id = User B UUID`. *Expected: Fails due to RLS `WITH CHECK` violation*.
- [ ] Log in as **User B**.
- [ ] Query the table via API. *Expected: Returns 0 rows (User A's row is isolated/invisible)*.
- [ ] Log in as **User A**. Update the row. *Expected: Success*.
- [ ] Log in as **User B**. Attempt to update or delete User A's row via API. *Expected: Fails / Zero rows affected (invisible).*

## 4. Duplicate Unique Constraints & Relationship Helpmates
- [ ] **KV Settings**: Insert a row into `app_settings` for User A with key `'app.theme'`, value `'dark'`. Attempt to insert a second row with key `'app.theme'` for User A. *Expected: Unique constraint violation on `(user_id, key)`.*
- [ ] **Logs (Composite)**: Insert a row into `dhikr_logs` for User A with tracker item ID X and date Y. Attempt to insert another row with the same tracker item ID X and date Y. *Expected: Composite Unique constraint violation on `(user_id, tracker_item_id, log_date)`.*
- [ ] **Cascade Deletion Test**: Delete a tracker item. Verify that related dhikr logs, reading logs, and reflection logs have their `tracker_item_id` set to `NULL` (and are **NOT** hard-deleted from the database).

## 5. Idempotency (`sync_operation_log`) Duplicate Operation Test
- [ ] As an admin (service_role), insert an operation into `sync_operation_log` with a random UUID `operation_id = X`, `operation_type = 'upsert'`, and `table_name = 'prayer_logs'`.
- [ ] Attempt to insert the exact same `operation_id = X` again. *Expected: Primary key violation.*
- [ ] As **User A**, attempt to `INSERT` a row into `sync_operation_log`. *Expected: RLS violation (no insert policy exists for authenticated users).*

## 6. Privacy & Reflection Checks
- [ ] Verify `reflection_logs` has strict `user_id = auth.uid()` RLS active.
- [ ] Verify that Supabase API (PostgREST) strictly filters these records so they cannot be anonymously queried.
- [ ] Ensure there are no database-level triggers or full-text search capabilities globally exposing content.
