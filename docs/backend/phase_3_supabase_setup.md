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
- [ ] Supabase project created
- [ ] PostgreSQL database available
- [ ] Supabase Auth enabled
- [ ] Development/staging/production separation planned

### Migration Files
- [ ] `0001_core_helpers.sql` exists
- [ ] `0002_user_profiles.sql` exists
- [ ] `0003_user_devices.sql` exists
- [ ] Migration order is documented (`0001` -> `0002` -> `0003`)

### user_profiles
- [ ] `public.user_profiles` exists
- [ ] `id` references `auth.users(id)` on delete cascade
- [ ] `locale` has default `'en'`
- [ ] `created_at` and `updated_at` exist
- [ ] `updated_at` trigger exists (`set_user_profiles_updated_at`)
- [ ] RLS enabled
- [ ] `SELECT` policy allows `id = auth.uid()`
- [ ] `INSERT` policy allows `id = auth.uid()`
- [ ] `UPDATE` policy allows `id = auth.uid()`
- [ ] No public read policy exists

### user_devices
- [ ] `public.user_devices` exists
- [ ] `id` is uuid primary key
- [ ] `user_id` references `auth.users(id)` on delete cascade
- [ ] `platform` check constraint exists (android, ios, web, windows, macos, linux, unknown)
- [ ] `user_id` index exists (`user_devices_user_id_idx`)
- [ ] `user_id` + `last_seen_at` index exists (`user_devices_user_last_seen_idx`)
- [ ] `updated_at` trigger exists (`set_user_devices_updated_at`)
- [ ] RLS enabled
- [ ] `SELECT` policy allows `user_id = auth.uid()`
- [ ] `INSERT` policy allows `user_id = auth.uid()`
- [ ] `UPDATE` policy allows `user_id = auth.uid()`
- [ ] `DELETE` policy allows `user_id = auth.uid()`
- [ ] No public read policy exists

### Architecture
- [ ] No Flutter screen reads Supabase
- [ ] No Riverpod presentation provider reads Supabase
- [ ] No feature cloud tables created in Phase 3
- [ ] No push sync implemented
- [ ] No pull sync implemented
- [ ] No bootstrap restore implemented
- [ ] No `service_role` key in client app
- [ ] No secrets committed

---

## Manual SQL Smoke Test

Run these verification queries in the Supabase **SQL Editor** to inspect the applied migrations, security setups, and indexing:

### 1. Verify Table and RLS Status
Ensure the tables exist in the `public` schema and that Row-Level Security (`rowsecurity`) is active (`t`):
```sql
select tablename, rowsecurity from pg_tables where schemaname = 'public';
```

### 2. Verify RLS Policies
Ensure that all CRUD policies are mapped correctly and only restrict access to `auth.uid()`:
```sql
select policyname, tablename, cmd from pg_policies where schemaname = 'public';
```

### 3. Verify Indexes
Check that the custom query and diagnostics indexes on `user_devices` have been successfully built:
```sql
select indexname, tablename from pg_indexes where schemaname = 'public';
```

---

## Next Phases
- **Phase 4:** Feature Cloud Tables (Prayers, Dhikr, Amal, etc.)
- **Phase 5:** Flutter Auth Integration
- **Phase 6:** Push Sync
- **Phase 7:** Pull Sync
- **Phase 8:** Bootstrap Restore
