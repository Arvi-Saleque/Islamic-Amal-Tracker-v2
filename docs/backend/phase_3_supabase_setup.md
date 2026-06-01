# Phase 3: Supabase Setup

## Overview
This phase prepares the cloud database foundation using Supabase. It strictly adheres to the offline-first architectural rule. The cloud database will act as a backup and synchronization hub, not the primary data source for the application screens.

## Architectural Constraints
- **Offline-First:** All UI reads come from local Drift database.
- **No Direct Cloud Reads in UI:** Presentation layer controllers and widgets do not query Supabase directly.
- **Scope limitation:** No sync engine logic, no auth UI, and no feature cloud tables in this phase.

## Current Setup
- Scaffolding of the `supabase/` directory.
- `supabase/migrations/0001_core_helpers.sql`: Creates a reusable trigger helper function `public.set_updated_at()` that is safe to run repeatedly and sets `NEW.updated_at = now()`. This function will be reused by `user_profiles`, `user_devices`, and future syncable tables.
- `supabase/migrations/0002_user_profiles.sql`: Creates `public.user_profiles` table which stores account-level app metadata (`display_name`, `avatar_url`, `locale`, `timezone`). The `id` column maps exactly to `auth.users.id`. This table is NOT the source of app tracking data; all app feature data remains local-first until sync phases.
- `supabase/migrations/0003_user_devices.sql`: Creates `public.user_devices` table. It identifies physical app installs/devices by matching `user_devices.id` with the local stable `deviceId`. It will be used later for sync operation logs, pull exclusions, diagnostics, and restore workflows. It does not make the app online-first.
- Strict RLS policies on `user_profiles` and `user_devices` ensuring users can only read and write their own data based on `auth.uid()`.

## Phase 3 Acceptance Checklist

Use this checklist to verify the Supabase setup in development, staging, and production environments.

### Supabase Project
- [x] Supabase project created
- [x] PostgreSQL database available
- [x] Supabase Auth enabled
- [x] Development/staging/production separation planned

### Migration Files
- [x] `0001_core_helpers.sql` exists
- [x] `0002_user_profiles.sql` exists
- [x] `0003_user_devices.sql` exists
- [x] Migration order is documented (`0001` -> `0002` -> `0003`)

### user_profiles
- [x] `public.user_profiles` exists
- [x] `id` references `auth.users(id)` on delete cascade
- [x] `locale` has default `'en'`
- [x] `created_at` and `updated_at` exist
- [x] `updated_at` trigger exists (`set_user_profiles_updated_at`)
- [x] RLS enabled
- [x] `SELECT` policy allows `id = auth.uid()`
- [x] `INSERT` policy allows `id = auth.uid()`
- [x] `UPDATE` policy allows `id = auth.uid()`
- [x] No public read policy exists

### user_devices
- [x] `public.user_devices` exists
- [x] `id` is uuid primary key
- [x] `user_id` references `auth.users(id)` on delete cascade
- [x] `platform` check constraint exists (android, ios, web, windows, macos, linux, unknown)
- [x] `user_id` index exists (`user_devices_user_id_idx`)
- [x] `user_id` + `last_seen_at` index exists (`user_devices_user_last_seen_idx`)
- [x] `updated_at` trigger exists (`set_user_devices_updated_at`)
- [x] RLS enabled
- [x] `SELECT` policy allows `user_id = auth.uid()`
- [x] `INSERT` policy allows `user_id = auth.uid()`
- [x] `UPDATE` policy allows `user_id = auth.uid()`
- [x] `DELETE` policy allows `user_id = auth.uid()`
- [x] No public read policy exists

### Architecture
- [x] No Flutter screen reads Supabase
- [x] No Riverpod presentation provider reads Supabase
- [x] No feature cloud tables created in Phase 3
- [x] No push sync implemented
- [x] No pull sync implemented
- [x] No bootstrap restore implemented
- [x] No `service_role` key in client app
- [x] No secrets committed


---

## Manual SQL Smoke Test

To inspect the applied migrations, security setups, and indexing, open the Supabase **SQL Editor** and run the contents of the `supabase/phase_3_smoke_checks.sql` file. 

This read-only script verifies:
1. Table existence
2. RLS activation status
3. Bound RLS policies
4. Query indexes
5. Trigger attachments

*Note: This script is for manual verification only and does not execute any data modifications.*

---

## Next Phases
- **Phase 4:** Feature Cloud Tables (Prayers, Dhikr, Amal, etc.)
- **Phase 5:** Flutter Auth Integration
- **Phase 6:** Push Sync
- **Phase 7:** Pull Sync
- **Phase 8:** Bootstrap Restore
