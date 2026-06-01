-- Migration 0004: Phase 4.1 Sync Helpers Documentation

-- 1. `set_updated_at()` trigger function
-- The `public.set_updated_at()` function was already created in `0001_core_helpers.sql`.
-- We will reuse this existing helper for all user-owned sync tables to automatically 
-- update the `updated_at` column before an update.

-- 2. Architecture documentation for syncable cloud tables:
-- 
-- * `id` (uuid): On all syncable user tables, the cloud primary key `id` MUST be the mobile-generated `remoteId`.
--   The backend must NEVER generate IDs for syncable user data to prevent conflicts.
-- 
-- * `deleted_at` (timestamptz): Used exclusively for soft deletes. Rows are never hard deleted 
--   by the client. The sync engine relies on this timestamp to propagate deletes.
-- 
-- * `version` (integer): Used for conflict detection. Must increment on every local update.
-- 
-- * `source_device_id` (uuid or text): Identifies which device last mutated the row. 
--   Critical for preventing echo-updates back to the originating device during sync.
-- 
-- * `updated_at` (timestamptz): Used for incremental pull/change ordering. The `set_updated_at()` 
--   trigger ensures this is updated server-side if modified manually or via dashboard.
-- 
-- * Row Level Security (RLS) MUST be enabled on all user-owned tables. 
--   All select/insert/update/delete operations MUST restrict access to `user_id = auth.uid()`.
-- 
-- * `last_synced_at` is purely local sync metadata and MUST NOT be added to cloud tables.

-- No custom PostgreSQL enums are created here. We prefer text columns plus CHECK constraints 
-- for operation_type/status-like values for easier migration and Supabase compatibility.
