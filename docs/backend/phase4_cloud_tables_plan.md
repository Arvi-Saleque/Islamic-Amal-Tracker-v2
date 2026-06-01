# Backend Phase 4: Cloud Tables Plan (Revised for Mapper Alignment)

## Current Supabase Migration Structure
The backend migration files represent the foundational setup and mapper alignment:
- `0001_core_helpers.sql`: Creates `public.set_updated_at()` trigger.
- `0002_user_profiles.sql`: Creates `public.user_profiles` with RLS and cascade deletion from `auth.users`.
- `0003_user_devices.sql`: Creates `public.user_devices`.
- `0004_phase4_01_sync_helpers.sql`: Shared sync trigger helper comments.
- `0005_phase4_02_settings_tables.sql`: Original settings tables (`app_settings`, `prayer_time_settings`, `notification_settings`).
- `0006_phase4_03_tracker_core_tables.sql`: Original definition tables.
- `0007_phase4_05_sync_operation_log.sql`: Idempotency logic table.
- `0008_phase4_06_rls_normalization.sql`: Standard RLS definitions.
- `0009_phase4_07_log_tables_part1.sql`: Original logs part 1 (`prayer_logs`, `daily_amal_logs`).
- `0010_phase4_08_log_tables_part2.sql`: Original logs part 2 (`dhikr_logs`, `reading_logs`, `reflection_logs`).
- `0011_phase4_09_kaza_and_dua_tables.sql`: Original kaza and dua user state tables.
- `0012_phase4_10_mapper_alignment.sql` (Corrective Migration): Adjusts the schemas across 13 tables to match local Drift sync mappers.

---

## Conventions for Common Cloud Columns
For all syncable user data tables, the standard sync column mapping is:
- `id` (uuid): Primary key. This is the mobile-generated `remoteId`.
- `user_id` (uuid): Foreign key to `auth.users(id)` (cascade on delete).
- `created_at` (timestamptz): Creation timestamp.
- `updated_at` (timestamptz): Trigger-enforced update timestamp for incremental pull.
- `deleted_at` (timestamptz): Soft delete column.
- `version` (integer): Conflict detection version counter.
- `source_device_id` (uuid): Tracks originating device to prevent echo updates.

---

## Naming & Column Mismatches Corrected in `0012`

1. **`app_settings`**:
   - *Issue*: Initially created as a 1:1 user record table containing theme/locale columns, but the client mapper expects a dynamic key/value structure.
   - *Fix*: Added `key` and `value` text columns with a composite `UNIQUE(user_id, key)` constraint. Dropped the old `UNIQUE(user_id)` constraint.
   - *Deferred Tables*: `prayer_time_settings` and `notification_settings` are deferred/reserved as no local Drift mappers exist. They are not utilized in sync.

2. **`tracker_categories`**:
   - *Fix*: Added `color_token` and `section` to match the exact mapper attributes.

3. **`tracker_items`**:
   - *Fix*: Added missing presentation and slot attributes: `section`, `tracker_type`, `target_value` (double precision), `icon_key`, `color_token`, `is_favorite`, `is_archived`, `reminder_enabled`, `routine_slot`.

4. **`reminder_categories`**:
   - *Fix*: Added `name`, `icon_key`, `color_token`, `is_default`, and `sort_order`. Dropped the `NOT NULL` constraint on `title` to accept name-based payloads safely.

5. **`reminder_rules`**:
   - *Fix*: Fully expanded columns to match the new smart reminder payload requirements, mapping target type/id, snooze rules, tone, and scheduling.

6. **`prayer_logs`**:
   - *Fix*: Replaced basic status collapsing with detailed rakat and status tracking (`fard_rakat`, `fard_status`, `punctuality_status`, `jamaat_status`, etc.) to match `PrayerSyncMapper`. Status check dropped.

7. **`daily_amal_logs`**:
   - *Fix*: Added `tracker_item_local_id`, `tracker_item_remote_id`, `completed_value` (double precision), `completed_at`, and `note`.

8. **`dhikr_logs`, `reading_logs`, `reflection_logs`**:
   - *Fix*: Refactored to map tracker_item_id and log_date accurately, and replaced old local_date unique indexes with composite indexes on `(user_id, tracker_item_id, log_date)`.
   - *Reflection Logs*: Mapped from local `GunahLogs`, default `is_private = true`, content nullable.

9. **`kaza_logs`**:
   - *Fix*: Added `log_date` to support audit dates.

---

## Phase 6 Sync Scoping Strategy

> [!IMPORTANT]
> To ensure low-risk deployments, the Phase 6 sync engine will begin exclusively with settings and master definitions:
> - **In Scope**: `app_settings` (KV settings), `tracker_categories`, and `tracker_items`.
> - **Deferred**: Obligatory history and sensitive logs (`prayer_logs`, `daily_amal_logs`, `dhikr_logs`, `reading_logs`, `reflection_logs`) must **NOT** be synced in Phase 6. This sync will be deferred until the core definition sync engine is robust and field-tested.
