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

## Next Phases
- **Phase 4:** Feature Cloud Tables (Prayers, Dhikr, Amal, etc.)
- **Phase 5:** Flutter Auth Integration
- **Phase 6:** Push Sync
- **Phase 7:** Pull Sync
- **Phase 8:** Bootstrap Restore
