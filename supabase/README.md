# Supabase Configuration

This directory contains the Supabase setup and migrations for the Islamic Amal Tracker (IAM).

## Workflow

- Migrations are stored in `migrations/`.
- Local development requires the Supabase CLI.
- Run `supabase start` to launch the local backend.
- Run `supabase db reset` to apply all migrations.

## Current Phase

We are currently at **Phase 3**, focusing purely on:
- Infrastructure setup
  - `0001_core_helpers.sql`: Creates the reusable `set_updated_at()` trigger function in the `public` schema. This helper is utilized by `user_profiles`, `user_devices`, and future syncable tables to automatically update the `updated_at` column.
  - `0002_user_profiles.sql`: Creates `public.user_profiles` (id references `auth.users.id`) for account-level app metadata (not app feature/tracking data). Data remains local-first until sync phases. Implements strict RLS policies ensuring users can only access their own profiles.
  - `0003_user_devices.sql`: Creates `public.user_devices` to track physical app installs. `id` matches the local stable device ID. Facilitates sync operation tracking without breaking offline-first architecture. Enforces strict RLS.
