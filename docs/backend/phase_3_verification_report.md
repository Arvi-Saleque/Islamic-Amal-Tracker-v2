# Phase 3 Verification Report

## 1. Phase Goal
Phase 3 creates secure Supabase cloud identity/database foundation only.

## 2. Files Added
- `supabase/migrations/0001_core_helpers.sql`
- `supabase/migrations/0002_user_profiles.sql`
- `supabase/migrations/0003_user_devices.sql`
- `supabase/README.md`
- `supabase/phase_3_smoke_checks.sql`
- `docs/backend/phase_3_supabase_setup.md`
- `test/architecture/no_direct_supabase_from_presentation_test.dart`
- `docs/backend/phase_3_verification_report.md`

## 3. Files Modified
- `backendphase3.md`

## 4. SQL Migrations
- `0001_core_helpers.sql`: Creates the reusable `set_updated_at()` PL/pgSQL trigger function in the public schema.
- `0002_user_profiles.sql`: Creates the `public.user_profiles` table to store display name, avatar, locale, and timezone, linked to `auth.users(id)` via foreign key with cascade deletion. Includes the updated_at trigger and strict RLS policies.
- `0003_user_devices.sql`: Creates the `public.user_devices` table to track device metadata (platform, app version, OS version, model, last seen), linked to `auth.users(id)` via foreign key with cascade deletion. Includes the updated_at trigger, platform constraints, indexes, and strict RLS policies.

## 5. RLS Summary
For `user_profiles`:
- select own profile only
- insert own profile only
- update own profile only

For `user_devices`:
- select own devices only
- insert own devices only
- update own devices only
- delete own devices only

## 6. Index Summary
List of `user_devices` indexes:
- `user_devices_user_id_idx` on `public.user_devices(user_id)`
- `user_devices_user_last_seen_idx` on `public.user_devices(user_id, last_seen_at desc)`

## 7. Security Notes
Confirmed:
- RLS enabled on all tables
- no public read policies
- no service_role key committed
- no secrets committed
- client app must never ship service_role key
- Android signing keys (e.g., `*.jks`, `*.keystore`, `key.properties`) and machine configuration files (`local.properties`) are securely untracked and fully ignored via root `.gitignore`. They must never be committed to Git.
- Only the non-sensitive `SUPABASE_URL` and `SUPABASE_ANON_KEY` are allowed to be configured inside the client application in future integration phases.

## 8. Architecture Notes
Confirmed:
- app remains local-first
- screens read Drift only
- Supabase is not used by presentation code
- no sync engine implemented yet
- no feature cloud tables implemented yet
- Architecture guard test `test/architecture/no_direct_supabase_from_presentation_test.dart` refined to exclude false-positive normal Dart constructors (`DateTime.fromMillisecondsSinceEpoch`, `Color.fromARGB`, `UriData.fromString`, `fromJson`, standard collections) by checking for file-level Supabase context.

## 9. Manual Verification
Reference for manual verification:
- `supabase/phase_3_smoke_checks.sql` (Successfully provided to allow developers to run direct read-only query checks).

## 10. Commands Run
- `flutter test test/architecture`: Passed successfully with 0 violations (all 16 architecture rules/test cases verified including custom edge case tests).
- `git status`: Checked working tree sanity.

## 11. Remaining Work (Future Phases)
- Phase 4: Feature Cloud Tables (Prayers, Dhikr, Amal, etc.)
- Phase 5: Flutter Auth Integration
- Phase 6: Push Sync
- Phase 7: Pull Sync
- Phase 8: Bootstrap Restore
