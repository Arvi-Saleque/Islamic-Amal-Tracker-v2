# Backend Phase 4: Cloud Tables Plan (Revised for Relationship ID Alignment)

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
- `0013_phase4_11_relationship_id_alignment.sql` (Relationship ID Alignment Migration): Adds local/remote ID helper columns and updates cascades to `ON DELETE SET NULL`.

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

## Relationship ID & Cascade Alignment (`0013`)

1. **`tracker_items`**:
   - *Issue*: Local database category ID (e.g. semantic string `category_dhikr_tasbih`) cannot be loaded into cloud `category_id` references which expect UUIDs.
   - *Fix*: Added `category_local_id` (text) and `category_remote_id` (uuid) helper columns. Sync payloads now resolve and map the category's remote UUID into `category_id`.

2. **`reminder_rules`**:
   - *Fix*: Added `category_local_id` (text) and `category_remote_id` (uuid) helper columns.

3. **`dhikr_logs`, `reading_logs`, `reflection_logs`**:
   - *Fix*: Dropped cascading tracker_item_id foreign keys and recreated them with `ON DELETE SET NULL`. This ensures soft deleting or modifying tracker definitions does not cascade-destroy historical logs.
   - *Helper Columns*: Added `tracker_item_local_id` (text) and `tracker_item_remote_id` (uuid) mapping helpers to each log.

4. **`kaza_logs`**:
   - *Fix*: Added optimized index on `(user_id, prayer_name, log_date)`.

---

## Phase 6 Sync Scoping Strategy

> [!IMPORTANT]
> To minimize risk and prove out sync reliability, the Phase 6 sync engine will begin exclusively with settings and master definitions:
> - **In Scope**: `app_settings` (KV settings), `tracker_categories`, and `tracker_items`.
> - **Category ID Resolution**: During the synchronization of `tracker_items` in Phase 6, the category's local ID (`row.categoryId`) must be resolved to its remote category UUID via a local category lookup before dispatching, ensuring the cloud `category_id` references a valid foreign UUID key.
> - **Deferred**: Obligatory history and sensitive logs (`prayer_logs`, `daily_amal_logs`, `dhikr_logs`, `reading_logs`, `reflection_logs`) must **NOT** be synced in Phase 6. This sync will be deferred until the core definition sync engine is robust and field-tested.
