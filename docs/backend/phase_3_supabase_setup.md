# Phase 3: Supabase Setup

## Overview
This phase prepares the cloud database foundation using Supabase. It strictly adheres to the offline-first architectural rule. The cloud database will act as a backup and synchronization hub, not the primary data source for the application screens.

## Architectural Constraints
- **Offline-First:** All UI reads come from local Drift database.
- **No Direct Cloud Reads in UI:** Presentation layer controllers and widgets do not query Supabase directly.
- **Scope limitation:** No sync engine logic, no auth UI, and no feature cloud tables in this phase.

## Current Setup
- Scaffolding of the `supabase/` directory.
- Migration definitions for `user_profiles` and `user_devices` (to be created next).
- RLS policies to ensure user data isolation.

## Next Phases
- **Phase 4:** Feature Cloud Tables (Prayers, Dhikr, Amal, etc.)
- **Phase 5:** Flutter Auth Integration
- **Phase 6:** Push Sync
- **Phase 7:** Pull Sync
- **Phase 8:** Bootstrap Restore
