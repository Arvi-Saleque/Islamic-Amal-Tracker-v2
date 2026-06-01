# Backend Phase 4: Cloud Tables Plan

## Current Supabase Migration Structure
The backend currently has three migration files representing Phase 3 (foundational setup):
- `0001_core_helpers.sql`: Creates `public.set_updated_at()` trigger.
- `0002_user_profiles.sql`: Creates `public.user_profiles` with RLS and cascade deletion from `auth.users`.
- `0003_user_devices.sql`: Creates `public.user_devices` with platform constraints, indexes, and strict RLS.

No user-data or sync tables have been created in the cloud yet.

## Current Local Syncable Tables
The local offline-first SQLite database (Drift) contains the following sync-enabled tables (including standard sync columns: `remoteId`, `userId`, `syncStatus`, `createdAt`, `updatedAt`, `deletedAt`, `version`, `lastSyncedAt`, `sourceDeviceId`):
- `AppSettings`
- `TrackerCategories`
- `TrackerItems`
- `PrayerLogs`
- `DailyAmalLogs`
- `DhikrLogs`
- `ReadingLogs`
- `GunahLogs`
- `KazaTrackers`
- `KazaLogs`
- `ReminderCategories`
- `ReminderRules`
- `DuaUserStates`

## Naming Mismatches & Risks
1. **`prayer_time_settings` & `notification_settings`**: These do not exist as separate local tables in Drift. Local architecture uses the generic `AppSettings` key-value table. **Risk**: If we create separate cloud tables, the sync mappers will need complex structural transformation, breaking the 1:1 mapping rule. It is recommended to stick to `app_settings` for all.
2. **`dhikr_items` & `reading_items`**: These do not exist as separate local tables. The local architecture uses a single `TrackerItems` table with a `trackerType` or `section` discriminator column. Creating separate cloud tables would heavily complicate sync logic.
3. **`reflection_logs`**: The local Drift table is named `GunahLogs`, though the sync mapper is named `ReflectionSyncMapper`. We should ensure the cloud table is named `reflection_logs` to match the intended business terminology, mapping to the local `remoteId`.
4. **`sync_operation_log`**: This table does not exist locally (local uses `SyncOutbox` and `SyncMetadata`). If this is intended for cloud-side auditing, it's a new backend-only table.
5. **ID Mapping Rule**: Local `remoteId` will directly map to the cloud PostgreSQL `id` (UUID). The cloud must NOT generate IDs for incoming syncable rows.

## Phase 4.1: Shared SQL Helpers
- **Helper Function Name**: `public.set_updated_at()`
- **Migration File Path**: `supabase/migrations/0004_phase4_01_sync_helpers.sql`
- **Reused Existing Helper**: Yes. The `set_updated_at` trigger was already defined in `0001_core_helpers.sql`, so it was not duplicated. The new migration file purely adds standard architectural documentation in SQL comments.

## Conventions for Common Cloud Columns
For all syncable user data tables, the standard sync column mapping will be:
- `id` (uuid): Primary key. This MUST be the mobile-generated `remoteId`.
- `user_id` (uuid): Foreign key to `auth.users(id)`. MUST be `NOT NULL` and cascade on delete.
- `created_at` (timestamptz): Creation timestamp. MUST be `NOT NULL DEFAULT now()`.
- `updated_at` (timestamptz): Update timestamp. MUST be `NOT NULL DEFAULT now()`. Used for incremental pull ordering.
- `deleted_at` (timestamptz): Nullable timestamp used exclusively for soft deletes.
- `version` (integer): Used for conflict detection. MUST be `NOT NULL DEFAULT 1`.
- `source_device_id` (uuid): Identifies the device that last mutated the row to prevent echo-updates.

*(Note: `last_synced_at` is purely local sync metadata and MUST NOT be added to cloud tables.)*

## Phase 4.2: Settings Tables
- **Migration File Path**: `supabase/migrations/0005_phase4_02_settings_tables.sql`
- **Schemas Implemented**:
  1. `app_settings`
  2. `prayer_time_settings`
  3. `notification_settings`

**Constraints & Nullable Decisions**:
- `app_settings.theme_mode`: Uses a `CHECK` constraint restricting values to `'system', 'light', 'dark'` or `NULL`.
- `prayer_time_settings.madhab`: Left as a nullable `TEXT` column without a rigid `CHECK` constraint. While `'hanafi'`, `'shafi'`, and `'standard'` are typical expected Adhan values, removing the constraint ensures the migration handles any legacy or custom strings from the offline storage gracefully.
- `notification_settings.default_snooze_minutes`: Uses a `CHECK` constraint ensuring the value is `>= 0` or `NULL`.
- All tables have `UNIQUE(user_id)` constraints since settings are 1:1 with the user.

**Mismatch with Local Drift Settings Model**:
The local offline database relies on a single generic key-value store (`AppSettings`) rather than strongly-typed structured tables.
- Creating structured `app_settings`, `prayer_time_settings`, and `notification_settings` in the cloud will require the future Sync Engine to dynamically serialize/deserialize these structured cloud columns into the local generic key-value store rows.

## Phase 4.3: Definition Tables
- **Migration File Path**: `supabase/migrations/0006_phase4_03_definition_tables.sql`
- **Schemas Implemented**:
  1. `tracker_categories`
  2. `tracker_items`
  3. `dhikr_items`
  4. `reading_items`
  5. `reminder_categories`
  6. `reminder_rules`

**Architecture Decisions**:
- **Restore Order**: Definition tables (categories, items, rules) MUST be restored/pulled *before* any daily logs. Log tables rely on these definition IDs as foreign keys.
- **On Delete Set Null**: `ON DELETE SET NULL` was used instead of `CASCADE` for foreign keys linking items to categories (and rules to categories). Since the app uses soft deletes (`deleted_at`), we must prevent a soft-deleted category from accidentally triggering a hard cascade destruction of historical log data or items at the database level.

**Local vs Cloud Mismatches**:
- `dhikr_items` and `reading_items` are created as distinct structured tables in the cloud. Locally, they do not exist as separate tables; the local Drift database uses a unified `tracker_items` table with a `trackerType` discriminator. The future Sync Engine will need to implement specific routing logic to map these three cloud tables into the single local table, or map the single local table outwards into the three cloud tables.

## Phase 4.5: Sync Operation Log
- **Migration File Path**: `supabase/migrations/0007_phase4_05_sync_operation_log.sql`
- **Schemas Implemented**:
  1. `sync_operation_log`

**Purpose**:
This table is strictly backend-internal. As the mobile app writes mutations to its local Drift `sync_outbox`, the future Phase 6 push sync will dispatch these operations to the cloud. The `sync_operation_log` tracks the `operation_id` to ensure idempotency. 

**Retry/Idempotency Scenario**:
The primary key `operation_id` serves as the idempotency key. If a mobile device encounters a network timeout and retries an operation that was already committed, the backend Phase 6 Edge Function/RPC will catch the primary key collision on `sync_operation_log` (or check for its existence). It will then gracefully return an `accepted` or `idempotent` status back to the client without mutating the actual data rows twice.

**Chosen RLS Policy**:
We implemented **Option A**: Conservative RLS. The table is backend-internal and will be mutated strictly by Supabase RPC or Edge Functions executing with a service role or elevated privileges during the sync transaction. We do NOT grant `INSERT/UPDATE/DELETE` access to authenticated users to prevent clients from tampering with the sync ledger. We only grant `SELECT` access for potential future client-side diagnostic tooling.

## Phase 4.6: RLS Normalization
- **Migration File Path**: `supabase/migrations/0008_phase4_06_rls_normalization.sql`

**Table-by-Table RLS Summary**:
All cloud tables created in Phase 4.2–4.5 already natively implemented rigorous RLS during their initial creation migrations (`0005`, `0006`, `0007`).
- `app_settings`, `prayer_time_settings`, `notification_settings`
- `tracker_categories`, `tracker_items`, `dhikr_items`, `reading_items`
- `reminder_categories`, `reminder_rules`
*Policy Pattern Enforced:*
- `SELECT`: `using (user_id = auth.uid())`
- `INSERT`: `with check (user_id = auth.uid())`
- `UPDATE`: `using (user_id = auth.uid()) with check (user_id = auth.uid())`
- `DELETE`: `using (user_id = auth.uid())`

**Special Policy for `sync_operation_log`**:
To prevent clients from tampering with the sync ledger, normal users are strictly limited to `SELECT` access for diagnostic purposes (`using (user_id = auth.uid())`). There are no `INSERT`, `UPDATE`, or `DELETE` policies for standard users. Mutations will be owned exclusively by Supabase RPC or Edge Functions executing with service role privileges.

**Sensitive Table SQL Comments**:
The `0008` migration adds explicit SQL comments to document sensitive logic directly in Postgres:
- `sync_operation_log`: `sync-internal/idempotency data`
- `reminder_rules`: `stores rules only, not device scheduled alarm IDs`
*(Note: The `reflection_logs` SQL comment will be applied during its creation in the upcoming log tables migration since it does not exist yet.)*

## Phase 4.7: Indexes and Constraints Verification
No new migration file was required for Phase 4.7 because all existing Phase 4 tables (`0005`, `0006`, `0007`) natively implemented the rigorous indexes and constraints during creation.

**Indexes Summary**:
- **Standard Sync Indexes**: Every table implements `(user_id)`, `(user_id, updated_at)`, and `(user_id, deleted_at)`.
- **Relationship Indexes**: Explicit compound indexes exist for `tracker_items(user_id, category_id)`, `reminder_rules(user_id, category_id)`, and `sync_operation_log(user_id, record_id)`.
- *(Future)*: The upcoming log tables will all enforce `(user_id, local_date)`.

**Constraints Summary**:
- `UNIQUE(user_id)` applied to all settings tables.
- `version >= 1` enforced on all sync tables.
- Numeric limits (`target_count >= 0`, `default_snooze_minutes >= 0`) and text bounds (`char_length > 0`) are actively enforced.
- *(Future)*: The upcoming log tables will enforce strict composite unique bounds (e.g., `UNIQUE(user_id, local_date, prayer_key)` for `prayer_logs`).

**Intentionally Loose Text Fields Summary**:
To gracefully prevent migration/runtime crashes during offline-to-cloud mapping, over-strict enum `CHECK` constraints were intentionally omitted for:
- `prayer_time_settings.madhab` and `calculation_method`
- `tracker_items.tracking_type`
- `reminder_rules.reminder_type` and `anchor_type`
These fields remain standard `TEXT` in Postgres.

## Phase 4.8: Schema Documentation
- **Deliverable**: [cloud_schema_phase4.md](file:///d:/work/app%20development/IAM%20v2/docs/backend/cloud_schema_phase4.md)

We have created comprehensive, developer-facing documentation mapping the exact behaviors, constraints, non-goals, and bootstrap-restore order required for Phase 6 (Push), Phase 7 (Pull), and Phase 8 (Bootstrap) to succeed. See the linked schema document for an exhaustive breakdown of the architectural rules.

## Proposed Migration File List for Phase 4 (Updated Sequence)
1. `0004_phase4_01_sync_helpers.sql` (Implemented)
2. `0005_phase4_02_settings_tables.sql` (Implemented)
3. `0006_phase4_03_definition_tables.sql` (Implemented)
4. `0007_phase4_05_sync_operation_log.sql` (Implemented)
5. `0008_phase4_06_rls_normalization.sql` (Implemented)
6. `0009_phase4_07_log_tables_part1.sql`
   - `prayer_logs`
   - `daily_amal_logs`
7. `0010_phase4_08_log_tables_part2.sql`
   - `dhikr_logs`
   - `reading_logs`
   - `reflection_logs` (mapping to local GunahLogs)
8. `0011_phase4_09_kaza_and_dua_tables.sql`
   - `kaza_trackers`
   - `kaza_logs`
   - `dua_user_states`

*(All tables will have RLS enabled, restricted to `user_id = auth.uid()`, and triggers for `set_updated_at()`)*
