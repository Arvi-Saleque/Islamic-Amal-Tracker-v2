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
- `user_profiles` table
- `user_devices` table
- Strict Row Level Security (RLS)
