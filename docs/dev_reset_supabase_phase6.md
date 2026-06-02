# Development Supabase Phase 6 Reset

This runbook resets only known IAM public app database objects in the existing linked Supabase project, then reapplies the repo migrations with `supabase db push --linked`.

Use this only for development projects. Do not run it against production.

## Prerequisites

- Supabase CLI available either as a global `supabase` command or through
  Node.js/npm as `npx --yes supabase`.
- The repo linked to the intended existing Supabase project.
- No service role key stored in the repo.

```bash
supabase login
supabase link --project-ref <project-ref>
```

On Windows PowerShell:

```powershell
supabase login
supabase link --project-ref <project-ref>
```

If Windows does not have a global `supabase` command but does have Node.js/npm,
the reset script automatically falls back to `npx --yes supabase`. No global npm
install is required.

Set the expected project ref before running the reset. The script compares this with `supabase/.temp/project-ref`.

```bash
SUPABASE_PROJECT_REF=<project-ref> bash scripts/dev_reset_supabase_phase6.sh
```

PowerShell:

```powershell
$env:SUPABASE_PROJECT_REF = '<project-ref>'
.\scripts\dev_reset_supabase_phase6.ps1
```

The script prints a destructive warning and requires this exact confirmation text:

```text
RESET_IAM_DEV_SUPABASE
```

## What It Deletes

The scripts drop only known IAM objects in the `public` schema:

- Tables from migrations `0002` through `0011`, including `user_profiles`, `user_devices`, `app_settings`, `tracker_categories`, `tracker_items`, logs, reminders, kaza, dua, and `sync_operation_log`.
- Public helper/RPC functions from migrations, including `set_updated_at()`, Phase 6 helper functions, and `sync_push_v1(jsonb)`.
- Policies, triggers, indexes, and foreign keys attached to those tables, via table drops.
- Remote migration history entries for local migration versions, by running `supabase migration repair <version> --status reverted --linked`, unless `SKIP_MIGRATION_REPAIR=1` is set.

## What It Does Not Delete

- It does not create a new Supabase project.
- It does not drop Supabase internal schemas: `auth`, `storage`, `realtime`, or `extensions`.
- It does not automate Auth user deletion.
- It does not require, store, or commit a service role key.

If test Auth users also need removal, use Supabase Dashboard > Authentication > Users, or run a separate one-off operation with credentials kept outside the repo.

## SQL Execution Fallback

The scripts prefer `supabase db query --linked` for cleanup and verification SQL. If your Supabase CLI version does not support `db query`, install a newer CLI.

As a fallback, the scripts can use `psql` only when `SUPABASE_DB_URL` is supplied as an environment variable. Do not commit that URL or write it into project files.

## Verify Success

The scripts run `supabase/phase_6_push_verification.sql` after `supabase db push --linked` when SQL execution is available.

You can also run the verification manually in the Supabase SQL Editor. Success means:

- `public.sync_push_v1(jsonb)` exists.
- Missing Phase 6 delete targets are accepted as idempotent no-ops.
- RLS is enabled on `app_settings`, `tracker_categories`, `tracker_items`, and `sync_operation_log`.
- Phase 6 ownership policies and expected indexes exist.
- The RPC comment confirms Phase 6 push-only scope.
