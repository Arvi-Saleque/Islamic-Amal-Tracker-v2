# Supabase Configuration & Migrations

Welcome to the backend configurations directory for the **Islamic Amal Tracker (IAM)** app.

---

## 1. Purpose
This folder contains the official backend schema and SQL migration files. IAM follows a strict **offline-first/local-first** synchronization design. The Supabase database behaves purely as a backup, authentication, synchronization hub, and diagnostics backend.

---

## 2. Phase 3 Scope
During Phase 3, we establish the initial cloud backend infrastructure focusing only on identity, devices, and strict isolation:
* **Core Helpers (`0001_core_helpers.sql`)**: Provides the reusable `public.set_updated_at()` PL/pgSQL function used to safely maintain timestamps across all tables.
* **User Profiles (`0002_user_profiles.sql`)**: Stores account-level app metadata (e.g., locale, display name, avatar, timezone). The `id` column maps one-to-one with `auth.users.id`.
* **User Devices (`0003_user_devices.sql`)**: Identifies physical app installations. The `id` maps to the stable, generated local client `deviceId` to log device states, handle pull exclusions, and enable clean diagnostics.
* **Strict Row-Level Security (RLS)**: Added to both `user_profiles` and `user_devices` to guarantee that authenticated users can *only* read, insert, update, or delete their own data.
* **Indexes**: Added optimized query indexes for `user_devices` on the foreign key (`user_id`) and chronological device diagnostics (`user_id, last_seen_at desc`).
* **Verification**: Provided `phase_3_smoke_checks.sql` containing manual, read-only queries for inspecting tables, RLS setups, indexes, and triggers.

---

## 3. Local-First Rule
IAM maintains an absolute separation of concerns regarding its database layer:
* **Presentation Independence**: Presentation layer widgets, controllers, and Riverpod providers do **NOT** query or write to Supabase directly. 
* **Drift Source of Truth**: The local Drift SQLite database remains the sole runtime source of truth for the Flutter app.
* **Service-Layer Only**: Supabase API calls are encapsulated strictly inside repository/service modules added during later Auth and Sync phases.

---

## 4. How to Apply Migrations Manually
If you are deploying manually using the Supabase Dashboard, copy and execute the SQL migration scripts in the **SQL Editor** in the exact sequential order listed below:
1. `migrations/0001_core_helpers.sql` (Creates trigger function helper)
2. `migrations/0002_user_profiles.sql` (Creates user profiles table and RLS policies)
3. `migrations/0003_user_devices.sql` (Creates user devices table, indexes, and RLS policies)

---

## 5. Supabase CLI Workflow (Optional)
For local development and automated CI/CD deployment, you can use the official Supabase CLI:

```bash
# 1. Log in to your Supabase account
supabase login

# 2. Link your local project directory to your remote database
supabase link --project-ref <your-project-ref>

# 3. Apply your migrations directly to the linked remote database
supabase db push
```

For a destructive development-only reset of the existing linked project before
reapplying these repo migrations, see
[`docs/dev_reset_supabase_phase6.md`](../docs/dev_reset_supabase_phase6.md).

---

## 6. Environment Variables Configuration
To integrate the client later, configure your environment with the following placeholders (do not hardcode these in source files):

* `SUPABASE_URL`: The API URL endpoint of your Supabase project.
* `SUPABASE_ANON_KEY`: The public API safe key for client queries (used with strict RLS policies).

> [!WARNING]
> **Security Rule:** Never include or reference the `service_role` key anywhere in the Flutter client code or as client configuration. The `service_role` key bypasses all RLS policies and must remain entirely confidential on secure server backends.

---

## 7. Production Safety Warning
* **Enable RLS**: Row-Level Security (RLS) **must** remain enabled on all tables at all times in production.
* **Strict Ownership Check**: Every table containing user data must have RLS policies explicitly restricting modifications by asserting `user_id = auth.uid()` or `id = auth.uid()`.
* **Future Tables**: Any feature tables introduced in subsequent phases (e.g., prayers, dhikr, reflections) must inherit the identical user ownership check models before launch.
