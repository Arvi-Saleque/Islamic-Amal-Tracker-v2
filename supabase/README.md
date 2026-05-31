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
- `user_profiles` table
- `user_devices` table
- Strict Row Level Security (RLS)
