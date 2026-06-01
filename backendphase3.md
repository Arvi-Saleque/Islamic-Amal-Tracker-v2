# Backend Phase 3: Supabase Project Setup

## Goal
Prepare the initial Supabase setup focusing only on `user_profiles`, `user_devices`, and RLS policies for a clean offline-first foundation.

## Tasks Completed
- [x] Inspected repository to ensure no conflicting Supabase setup existed.
- [x] Created `supabase/migrations` directory structure.
- [x] Created `supabase/README.md` explaining the workflow.
- [x] Created `docs/backend/phase_3_supabase_setup.md` outlining the Phase 3 plan.
- [x] Implemented first migration `supabase/migrations/0001_core_helpers.sql` with the reusable `set_updated_at()` PL/pgSQL trigger function.
- [x] Implemented migration `supabase/migrations/0002_user_profiles.sql` with strict RLS policies and `set_updated_at` trigger.
- [x] Implemented migration `supabase/migrations/0003_user_devices.sql` tracking physical devices with strict RLS policies.
- [x] Completed safe Supabase setup developer documentation in `supabase/README.md` containing local-first architectural warnings, environment configurations, and manual deployment guidelines.
- [x] Created Phase 3 Verification & Acceptance Checklist with smoke test SQL utility queries in `docs/backend/phase_3_supabase_setup.md`.
- [x] Added `supabase/phase_3_smoke_checks.sql` containing read-only diagnostic queries for easy validation.
- [x] Implemented architecture guard test `test/architecture/no_direct_supabase_from_presentation_test.dart` to prevent accidental direct Supabase usage (package imports, instance references, raw `.from(...)` query calls) in presentation/UI files.
- [x] Generated Phase 3 Final Verification Report in `docs/backend/phase_3_verification_report.md`.
- [x] Performed final checklist verification for Phase 3 (Supabase migrations, RLS policies, indexes, and documentation).
- [x] Validated strict UI separation via automated architecture tests (`test/architecture/no_direct_supabase_from_presentation_test.dart` and `test/architecture/offline_first_architecture_test.dart`), passing with 0 violations.
- [x] Refined the architecture guard test to prevent false-positives on standard Dart APIs (`DateTime.from`, `Color.from`, `List.from`, `Map.from`, etc.) using context-aware file-level Supabase detection.
- [x] Completed and verified documentation constraints to ensure no direct Supabase read/writes in screens, feature cloud tables are Phase 4, Flutter auth is Phase 5, and sync features are later phases.
- [x] Added robust support for matching generic type arguments in `.from<T>(...)` Supabase client queries to the architecture guard.
- [x] Ensured Git hygiene for Android build files by validating that `.gitignore` correctly ignores signing keys, local properties, and keystore passwords.

## Architecture Rules
- App remains offline-first and local-first (Drift is the only source of truth for the UI).
- No Flutter UI/Controller reads directly from Supabase.
- Only auth, backup, sync, and future dashboard features go to Supabase.
- Local schema stays mostly unchanged.
- Strict static analysis architecture tests enforce boundaries under `test/architecture`.


