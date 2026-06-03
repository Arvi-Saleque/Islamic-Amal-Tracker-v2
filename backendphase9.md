# Backend Phase 9 Readiness Report

Date: 2026-06-03

Scope: audit the current repository before implementing Backend Phase 9, "Sync all important feature data." This report intentionally makes no broad code changes. Screens already follow the local-first rule: they read Drift through repositories/providers; Supabase is used through sync, backup, restore, auth, and backend repair paths.

## Executive Summary

Backend Phase 9 is partially complete and the currently enabled Phase 9 table set passes automated verification.

The live push/pull/bootstrap set now covers settings through `app_settings`, tracker definitions, prayer logs, daily amal logs, dhikr items/logs, reading items/logs, kaza trackers/logs, reminder categories/rules, and dua user states. Screens remain local-first: presentation code does not read Supabase directly, and feature writes stay behind repositories or approved sync/restore infrastructure.

Phase 9 is not fully complete for the original "every important data item" goal because:

- `reflection_logs` are security-audited but still intentionally excluded from live push/pull/bootstrap allowlists.
- Cloud `prayer_time_settings` and `notification_settings` tables exist, but the local app currently stores these preferences through generic `app_settings` keys rather than standalone sync tables.
- Supabase CLI is not installed locally, so migration execution has not been verified against a live local Supabase instance from this machine.

## Implementation Update: Backend Phase 9D Daily Amal Logs

Status: implemented and verified on 2026-06-03.

Phase 9D adds sync coverage for `daily_amal_logs` only, building on the existing Phase 9A/9B settings/definitions work and the in-progress Phase 9C prayer/kaza working tree.

What changed:

- `daily_amal_logs` is now in the backend push and pull table allowlists.
- Push acknowledgement/conflict local apply now updates `DailyAmalLogs`.
- Pull apply now handles `daily_amal_logs` upsert/delete, resolves `tracker_item_remote_id` to local `TrackerItems.id`, and merges same item/date rows to avoid duplicates.
- Bootstrap restore models now require the exact `daily_amal_logs` table key.
- Bootstrap restore mapper and applicator now apply restore order: `tracker_categories` -> `tracker_items` -> `daily_amal_logs`.
- `DailyAmalSyncMapper` now requires a stable tracker item remote ID for cloud payloads; it no longer falls back to local `trackerItemId`.
- Supabase migration `0018_phase9_prayer_kaza.sql` was extended for Phase 9D because it already replaces the active Phase 9 RPCs in the current worktree.
- Added manual verification checklist: `docs/backend/phase9d_daily_amal_manual_verification_checklist.md`.

Migration changes:

- `daily_amal_logs.tracker_item_remote_id` is normalized to `uuid`.
- Cloud uniqueness is enforced with `unique(user_id, tracker_item_remote_id, local_date)`.
- `daily_amal_logs.tracker_item_remote_id` references `tracker_items(id)`.
- `daily_amal_logs` now has `server_version`, `(user_id, server_version)` index, and server-version trigger.
- `sync_phase6_row_state`, `sync_push_v1`, `sync_pull_v1`, and `sync_bootstrap_restore_v1` now include `daily_amal_logs`.
- Push rejects daily amal payloads that do not provide a valid parent `tracker_item_remote_id`.

Tests added/updated:

- Mapper tests verify daily amal payloads use `tracker_item_remote_id` and reject missing parent remote IDs.
- Pull tests verify `tracker_item_remote_id` resolves to the local tracker item row, duplicate same item/date rows are merged, and soft delete is applied.
- Bootstrap restore tests verify daily logs restore after tracker items and do not enqueue outbox rows.
- Restore model/client tests include the exact `daily_amal_logs` table key and safe diagnostics count logging.
- SQL contract test verifies daily amal stable relationship, uniqueness, and RPC coverage.
- Architecture tests now allow backend sync/restore infrastructure to mutate Drift directly while preserving the presentation/offline-first rules.

Verification commands:

- `flutter analyze` - passed.
- `flutter test test/features/sync/sync_mappers_test.dart` - passed.
- `flutter test test/core/sync/phase7_pull_sync_test.dart` - passed.
- `flutter test test/core/restore/bootstrap_restore_applicator_test.dart test/core/restore/bootstrap_restore_table_mapper_test.dart test/core/restore/bootstrap_restore_models_test.dart` - passed.
- `flutter test test/features/tracker/tracker_repository_test.dart -r compact` - passed.
- `flutter test test/architecture test/core/sync/sync_architecture_test.dart -r compact` - passed.
- `flutter test test/core/sync/backend_phase9d_sql_contract_test.dart -r compact` - passed.
- `flutter test -r compact` - passed, 631 tests.

Remaining gaps after Phase 9D:

- Phase 9C prayer/kaza code and migration were already present in the worktree before Phase 9D; this pass preserved and tested around it, but did not complete a separate Phase 9C audit.
- `dhikr_logs`, `reading_logs`, `reflection_logs`, `reminder_categories`, `reminder_rules`, and `dua_user_states` still need full push/pull/bootstrap/local-applier coverage.
- `dhikr_items` and `reading_items` still need a final cloud strategy decision because local Drift uses `tracker_items` section rows while cloud has separate definition tables.
- `prayer_time_settings` and `notification_settings` still need a local-table-vs-`app_settings` decision.
- Supabase CLI was not installed, so no `supabase migration new` command could be used; the migration was edited using the repository's current numbered migration convention.

## Implementation Update: Backend Phase 9E Dhikr Logs

Status: implemented and verified on 2026-06-03.

Phase 9E adds v1 final-state sync coverage for `dhikr_logs` only. It does not add event-based `dhikr_count_events`.

What changed:

- `dhikr_logs` is now in the backend push and pull table allowlists.
- Push acknowledgement/conflict local apply now updates `DhikrLogs`.
- Pull apply now handles `dhikr_logs` upsert/delete, resolves `dhikr_item_remote_id`/compatible tracker aliases to the local Drift `TrackerItems.id`, and merges same item/date rows to avoid duplicates.
- Bootstrap restore models now require the exact `dhikr_logs` table key.
- Bootstrap restore mapper and applicator now apply `dhikr_items` before `dhikr_logs`.
- `DhikrSyncMapper` now requires a stable parent remote ID for log payloads; it emits `dhikr_item_remote_id` plus compatibility tracker aliases and no longer falls back to the local item id.
- Supabase migration `0018_phase9_prayer_kaza.sql` was extended for Phase 9E because it already replaces the active Phase 9 RPCs in the current worktree.
- Added manual verification checklist: `docs/backend/phase9e_dhikr_logs_manual_verification_checklist.md`.

Migration changes:

- `dhikr_logs.dhikr_item_remote_id` is added and normalized to `uuid`.
- Cloud uniqueness is enforced with `unique(user_id, dhikr_item_remote_id, local_date)`.
- `dhikr_logs.dhikr_item_remote_id` references `dhikr_items(id)`.
- `dhikr_logs` now has `server_version`, `(user_id, server_version)` index, and server-version trigger.
- `sync_phase6_row_state`, `sync_push_v1`, `sync_pull_v1`, and `sync_bootstrap_restore_v1` now include `dhikr_logs`.
- Push rejects dhikr log payloads that do not provide a valid parent `dhikr_item_remote_id`.
- Push uses final-state upsert semantics for `completed_count`/`current_count`; it does not add deltas on retry.

Tests added/updated:

- Mapper tests verify dhikr log payloads use `dhikr_item_remote_id`, include final count fields, and reject missing parent remote IDs.
- Dhikr feature sync tests verify increment/decrement/reset outbox payloads contain stable parent remote UUIDs and final count values.
- Repository atomicity tests verify a dhikr increment rolls back when outbox enqueue fails.
- Pull tests verify `dhikr_item_remote_id` resolves to the local dhikr item row, duplicate same item/date rows are merged, and soft delete is applied.
- Bootstrap restore tests verify dhikr logs restore after dhikr item definitions and do not enqueue outbox rows.
- Restore model/client tests include the exact `dhikr_logs` table key and safe diagnostics count logging.
- SQL contract test verifies dhikr stable relationship, uniqueness, RPC coverage, and final-state/idempotency expectations.

Verification commands:

- `flutter analyze` - passed.
- `flutter test test/features/sync/sync_mappers_test.dart test/features/tracker/dhikr_sync_test.dart test/core/sync/syncable_repository_atomicity_test.dart test/core/sync/phase7_pull_sync_test.dart test/core/restore/bootstrap_restore_models_test.dart test/core/restore/bootstrap_restore_table_mapper_test.dart test/core/restore/bootstrap_restore_applicator_test.dart test/core/restore/infrastructure/supabase_bootstrap_restore_client_test.dart test/core/sync/backend_phase9e_sql_contract_test.dart test/core/sync/phase6_sync_tables_test.dart test/architecture test/core/sync/sync_architecture_test.dart -r compact` - passed.
- `flutter test test/core/sync/sync_batcher_test.dart test/core/sync/sync_push_models_test.dart -r compact` - passed.
- `flutter test -r compact` - passed, 643 tests.

Remaining gaps after Phase 9E:

- `reading_logs`, `reflection_logs`, `reminder_categories`, `reminder_rules`, and `dua_user_states` still need full push/pull/bootstrap/local-applier coverage.
- `reading_items` still needs the same final cloud strategy confirmation as the dhikr definitions path.
- `prayer_time_settings` and `notification_settings` still need a local-table-vs-`app_settings` decision.
- Supabase CLI is still not installed locally, so migration changes are verified through repository SQL contract tests rather than Supabase CLI migration tooling.

## Implementation Update: Backend Phase 9F Reading Logs

Status: implemented and verified on 2026-06-03.

Phase 9F adds sync coverage for `reading_logs`.

What changed:

- `reading_logs` is now in the backend push and pull table allowlists.
- Push acknowledgement/conflict local apply now updates `ReadingLogs`.
- Pull apply now handles `reading_logs` upsert/delete, resolves `tracker_item_remote_id` to local `TrackerItems.id`, and merges same item/date rows to avoid duplicates.
- Bootstrap restore models now require the exact `reading_logs` table key.
- Bootstrap restore mapper and applicator now apply `reading_logs` after `reading_items`.
- `ReadingSyncMapper` requires a stable parent remote ID for payloads.
- Added Supabase migration `0019_phase9f_reading_logs.sql` for constraints, server_version, and RPC `sync_bootstrap_restore_v1`.

Remaining gaps after Phase 9F:

- `reflection_logs`, `reminder_categories`, `reminder_rules`, and `dua_user_states` still need full push/pull/bootstrap/local-applier coverage.
- `reading_items` needs the same cloud strategy confirmation as dhikr.
- `prayer_time_settings` and `notification_settings` still need a local-table-vs-`app_settings` decision.

## Drift Table Sync Columns

Required columns checked: `remoteId`, `userId`, `syncStatus`, `createdAt`, `updatedAt`, `deletedAt`, `version`, `lastSyncedAt`, `sourceDeviceId`.

| Wire table | Local Drift table | Sync columns | Notes |
| --- | --- | --- | --- |
| `app_settings` | `AppSettings` | Complete | In `lib/src/core/database/tables/settings_tables.dart`. |
| `prayer_time_settings` | None | Missing table | Cloud table exists, local settings are not modeled as a standalone sync table. |
| `notification_settings` | None | Missing table | Cloud table exists, local settings are not modeled as a standalone sync table. |
| `tracker_categories` | `TrackerCategories` | Complete | In `tracker_tables.dart`. |
| `tracker_items` | `TrackerItems` | Complete | Base local table for daily amal item definitions. |
| `daily_amal_logs` | `DailyAmalLogs` | Complete | Local relationship is `trackerItemId` to local `TrackerItems.id`. |
| `dhikr_items` | `TrackerItems` filtered by `section == dhikr` | Complete through `TrackerItems` | No separate Drift table. |
| `dhikr_logs` | `DhikrLogs` | Complete | Local relationship is `trackerItemId` to local `TrackerItems.id`. |
| `reading_items` | `TrackerItems` filtered by `section == reading` | Complete through `TrackerItems` | No separate Drift table. |
| `reading_logs` | `ReadingLogs` | Complete | Local relationship is `trackerItemId` to local `TrackerItems.id`. |
| `reflection_logs` | `GunahLogs` | Complete | Logical sync name maps to `gunah_logs`. |
| `kaza_trackers` | `KazaTrackers` | Complete | Relationship identity is by `prayerName`, not parent id. |
| `kaza_logs` | `KazaLogs` | Complete | Relationship identity is by `prayerName`, not parent tracker id. |
| `reminder_categories` | `ReminderCategories` | Complete | In `reminder_tables.dart`. |
| `reminder_rules` | `ReminderRules` | Complete | Local `categoryId` is local-only; mapper can include remote category id. |
| `dua_user_states` | `DuaUserStates` | Complete | References seeded `duaId`, which is stable app content id. |
| `prayer_logs` | `PrayerLogs` | Complete | In `prayer_tables.dart`. |

## Repository Atomicity

Current pattern: local row mutation and `sync_outbox` enqueue are wrapped in `SyncRepositoryTransaction.runSyncWrite(...)` or a Drift `transaction`.

| Table | Repository write path | Atomic? | Notes |
| --- | --- | --- | --- |
| `app_settings` | `lib/src/features/settings/data/settings_repository.dart` | Yes | Uses `_database.transaction` around setting update/delete and outbox enqueue. |
| `tracker_categories` | `lib/src/features/tracker/data/tracker_repository_categories.dart` | Yes | Create/update/archive use sync transaction. |
| `tracker_items`, `dhikr_items`, `reading_items` | `tracker_repository_items.dart` plus shared helpers in `tracker_repository.dart` | Yes | Logical wire table is chosen from `TrackerItems.section`. |
| `daily_amal_logs` | `tracker_repository_daily_amal.dart` | Yes | Create/update plus outbox enqueue in one sync transaction. |
| `dhikr_logs` | `tracker_repository_dhikr.dart` | Yes | Create/update plus outbox enqueue in one sync transaction. |
| `reading_logs` | `tracker_repository_reading.dart` | Yes | Create/update plus outbox enqueue in one sync transaction. |
| `reflection_logs` | `tracker_repository_reflection.dart` | Yes | Upsert/delete plus outbox enqueue in one sync transaction. |
| `kaza_trackers`, `kaza_logs` | `lib/src/features/prayer/data/kaza_repository.dart` | Yes | Multi-row kaza updates enqueue all affected rows in one transaction. System-generated initial trackers intentionally skip enqueue. |
| `reminder_categories` | `lib/src/features/reminders/data/reminder_category_repository.dart` | Yes | Create/update/delete use sync transaction. |
| `reminder_rules` | `lib/src/features/reminders/data/reminder_repository*.dart` | Yes | Save/disable/repair paths use sync transaction. Some tracker reminder flag updates cascade through `TrackerRepository`. |
| `dua_user_states` | `lib/src/features/dua/data/dua_repository.dart` | Yes | Upsert/delete use sync transaction. |
| `prayer_logs` | `lib/src/features/prayer/data/prayer_repository.dart` | Yes | User edits enqueue. System-generated daily log creation and some elapsed auto-updates intentionally avoid outbox unless the row is already pending. |

Existing atomicity test coverage is strongest for `app_settings`, `prayer_logs`, `daily_amal_logs`, `reminder_rules`, and `kaza_trackers/kaza_logs` in `test/core/sync/syncable_repository_atomicity_test.dart`. Add missing failure-rollback tests for `dhikr_logs`, `reading_logs`, `reflection_logs`, `tracker_categories`, `tracker_items`, `reminder_categories`, and `dua_user_states`.

## File Inventory By Table

There are no dedicated Drift DAO files for each feature table. Repositories generally use `AppDatabase` directly. Shared sync DAOs are `lib/src/core/sync/sync_outbox_dao.dart` and `lib/src/core/sync/sync_metadata_dao.dart`.

| Table | Repository file | DAO file | Mapper file | Cloud migration files | Existing tests | Missing tests |
| --- | --- | --- | --- | --- | --- | --- |
| `app_settings` | `settings_repository.dart` | Direct `AppDatabase`; sync DAOs only | `settings_sync_mapper.dart` | `0005`, `0012`, `0014`, `0015`, `0016` | `settings_sync_test.dart`, `phase6_local_write_outbox_test.dart`, `phase7_pull_sync_test.dart`, restore tests | Phase 9 all-table push/pull/restore regression after expansion. |
| `prayer_time_settings` | None | None | None | `0005` | None | Decide whether to sync as standalone table or store in `app_settings`; add mapper/repo/RPC tests if standalone. |
| `notification_settings` | None | None | None | `0005` | None | Same decision as prayer time settings. |
| `tracker_categories` | `tracker_repository_categories.dart` | Direct `AppDatabase`; sync DAOs only | `tracker_sync_mapper.dart` | `0006`, `0012`, `0014`, `0015`, `0016` | `tracker_repository_test.dart`, `phase6_local_write_outbox_test.dart`, pull/restore tests | Atomic rollback test and Phase 9 restore-all regression. |
| `tracker_items` | `tracker_repository_items.dart` | Direct `AppDatabase`; sync DAOs only | `tracker_sync_mapper.dart` | `0006`, `0012`, `0013`, `0014`, `0015`, `0016` | `tracker_repository_test.dart`, `phase6_local_write_outbox_test.dart`, pull/restore tests | Atomic rollback test and parent-missing pull diagnostics. |
| `daily_amal_logs` | `tracker_repository_daily_amal.dart` | Direct `AppDatabase`; sync DAOs only | `daily_amal_sync_mapper.dart` | `0009`, `0012` | `tracker_repository_test.dart`, `sync_mappers_test.dart`, atomicity test | Push/pull/local-applier/bootstrap tests. |
| `dhikr_items` | `tracker_repository_items.dart` | Direct `AppDatabase`; sync DAOs only | `dhikr_sync_mapper.dart` | `0006` plus likely needs alignment with `tracker_items` approach | `dhikr_sync_test.dart`, `sync_mappers_test.dart` | Decide whether cloud table remains separate or aliases `tracker_items`; add push/pull/bootstrap tests. |
| `dhikr_logs` | `tracker_repository_dhikr.dart` | Direct `AppDatabase`; sync DAOs only | `dhikr_sync_mapper.dart` | `0010`, `0012`, `0013` | `dhikr_sync_test.dart`, `sync_mappers_test.dart` | Atomic rollback, push/pull/local-applier/bootstrap tests. |
| `reading_items` | `tracker_repository_items.dart` | Direct `AppDatabase`; sync DAOs only | `reading_sync_mapper.dart` | `0006` plus likely needs alignment with `tracker_items` approach | `reading_sync_test.dart`, `sync_mappers_test.dart` | Decide whether cloud table remains separate or aliases `tracker_items`; add push/pull/bootstrap tests. |
| `reading_logs` | `tracker_repository_reading.dart` | Direct `AppDatabase`; sync DAOs only | `reading_sync_mapper.dart` | `0010`, `0012`, `0013` | `reading_sync_test.dart`, `sync_mappers_test.dart` | Atomic rollback, push/pull/local-applier/bootstrap tests. |
| `reflection_logs` | `tracker_repository_reflection.dart` | Direct `AppDatabase`; sync DAOs only | `reflection_sync_mapper.dart` | `0010`, `0012`, `0013` | `reflection_sync_test.dart`, `sync_mappers_test.dart` | Atomic rollback, push/pull/local-applier/bootstrap tests with privacy expectations. |
| `kaza_trackers` | `kaza_repository.dart` | Direct `AppDatabase`; sync DAOs only | `kaza_sync_mapper.dart` | `0011` | `kaza_sync_test.dart`, atomicity test | Push/pull/local-applier/bootstrap tests. |
| `kaza_logs` | `kaza_repository.dart` | Direct `AppDatabase`; sync DAOs only | `kaza_sync_mapper.dart` | `0011`, `0012`, `0013` | `kaza_sync_test.dart`, atomicity test | Push/pull/local-applier/bootstrap tests; decide if kaza tracker remote FK is needed. |
| `reminder_categories` | `reminder_category_repository.dart` | Direct `AppDatabase`; sync DAOs only | `reminder_sync_mapper.dart` | `0006`, `0012` | `reminder_repository_test.dart` covers category outbox | Atomic rollback, push/pull/local-applier/bootstrap tests. |
| `reminder_rules` | `reminder_repository*.dart` | Direct `AppDatabase`; sync DAOs only | `reminder_sync_mapper.dart` | `0006`, `0012`, `0013` | `reminder_repository_test.dart`, atomicity test | Push/pull/local-applier/bootstrap tests and category remote-id resolution tests. |
| `dua_user_states` | `dua_repository.dart` | Direct `AppDatabase`; sync DAOs only | `dua_user_state_sync_mapper.dart` | `0011` | `dua_repository_test.dart`, `sync_mappers_test.dart` | Atomic rollback, push/pull/local-applier/bootstrap tests. |
| `prayer_logs` | `prayer_repository.dart` | Direct `AppDatabase`; sync DAOs only | `prayer_sync_mapper.dart` | `0009`, `0012` | `prayer_repository_test.dart`, `sync_mappers_test.dart`, atomicity test | Push/pull/local-applier/bootstrap tests. |

## Relationship Identity Audit

Rule: cloud payloads and cloud relationships must not depend on local auto-increment/local-only IDs for cross-table relationships. Stable remote UUID relationships must be used.

Current findings:

- `daily_amal_logs`: repository resolves parent tracker item and passes `trackerItemRemoteId`; payload contains `tracker_item_id` and `tracker_item_remote_id` as the remote UUID. Risk: `DailyAmalSyncMapper` falls back to `row.trackerItemId` if the caller does not supply `trackerItemRemoteId`.
- `dhikr_logs`: same pattern as daily amal logs. Repository path is good; mapper fallback is risky.
- `reading_logs`: same pattern as daily amal logs. Repository path is good; mapper fallback is risky.
- `reflection_logs`: same pattern as daily amal logs. Repository path is good; mapper fallback is risky.
- `reminder_rules`: repository resolves `ReminderCategory.remoteId` and passes `categoryRemoteId`; payload contains `category_id` and `category_remote_id` as remote UUID when category exists. Risk: mapper falls back to local `categoryId` if no remote category is supplied.
- `tracker_items`, `dhikr_items`, `reading_items`: repositories resolve `TrackerCategory.remoteId`; mapper fallback to local category id is risky if called without remote id.
- `kaza_logs`: local and cloud schemas relate by `prayer_name`, not by `kaza_tracker_id`. This avoids local-id leakage, but if Phase 9 wants explicit kaza tracker relationships, add `kaza_tracker_id`, `kaza_tracker_local_id`, and `kaza_tracker_remote_id` columns and payload tests.

Recommended Phase 9 hardening: make parent remote IDs required for log/item/rule mappers that write cloud FK columns, or have mappers throw when required parent remote IDs are missing. Existing repository tests should then assert this invariant.

## Sync Engine Coverage

| Area | Currently included | Missing for Phase 9 |
| --- | --- | --- |
| Push batching | `Phase6SyncTables.allowed`: `app_settings`, `tracker_categories`, `tracker_items` | All remaining Phase 9 tables. |
| Push request validation | `SyncPushRequest` and `PendingSyncOperation` still call `Phase6SyncTables.requireAllowed` | Replace with Phase 9 table set or configurable sync version table set. |
| Push local apply | `Phase6SyncLocalApplier` marks synced/conflict for only `app_settings`, `tracker_categories`, `tracker_items` | Mark synced/conflict for every Phase 9 local table, including logical mappings. |
| Pull change parsing | `SyncPullChange.fromJson` calls `Phase7PullTables.requireAllowed` | Add Phase 9 tables. |
| Pull local apply | `SyncPullChange` calls `Phase7PullTables.requireAllowed` | Add Phase 9 tables. |
| Pull local apply | `Phase7SyncRemoteApplier` handles only app settings, tracker categories, tracker items | Implement dependency-ordered upsert/delete for every Phase 9 table. |
| Bootstrap restore client/model | Models currently accept only `app_settings`, `tracker_categories`, `tracker_items` and reject unexpected table keys | Extend models to Phase 9 table set. |
| Bootstrap restore table mapper | Maps only app settings/categories/items | Add all Phase 9 row-to-change mappers. |
| Bootstrap restore applicator | Clears/applies only tracker categories/items plus app settings | Add dependency-ordered restore for all Phase 9 tables. |
| Local restore transaction | Exists and is atomic, but only for Phase 8 table set | Expand clear/apply order and metadata counts. |
| Post-restore hooks | Provider invalidation is broad; full bootstrap restore request has `rescheduleReminders=false`, `reschedulePrayerRelativeAlarms=false` | Set reminder reschedule hooks true once `reminder_rules` restore is included; consider prayer/kaza/stat rebuild after logs restore. |

## Supabase Migration Audit

All listed cloud tables use `id uuid primary key` as remote identity and have `user_id`, `updated_at`, `deleted_at`, `version`, `source_device_id`, RLS enabled, user-owned policies, and useful user/date/update indexes from Phase 4 migrations. The main missing sync-incremental column is `server_version`.

| Cloud table | Exists | RLS/auth.uid policies | Useful indexes | `server_version` | Notes |
| --- | --- | --- | --- | --- | --- |
| `app_settings` | Yes | Yes | `user_id`, `user_id/key`, `user_id/updated_at`, `user_id/deleted_at`, `user_id/server_version` | Yes | Aligned to key/value in `0012`. |
| `prayer_time_settings` | Yes | Yes | `user_id`, `updated_at`, `deleted_at` | No | No local table/mapper. |
| `notification_settings` | Yes | Yes | `user_id`, `updated_at`, `deleted_at` | No | No local table/mapper. |
| `tracker_categories` | Yes | Yes | `user_id`, sort, updated/deleted, server_version | Yes | `section`, `color_token` added in `0012`. |
| `tracker_items` | Yes | Yes | `user_id/category_id`, sort, updated/deleted, server_version | Yes | Relationship columns added in `0013`. |
| `dhikr_items` | Yes | Yes | `user_id`, sort, updated/deleted | No | Local app uses `tracker_items` with section `dhikr`, so cloud strategy needs a decision. |
| `reading_items` | Yes | Yes | `user_id`, sort, updated/deleted | No | Local app uses `tracker_items` with section `reading`, so cloud strategy needs a decision. |
| `prayer_logs` | Yes | Yes | `user_id/local_date`, updated/deleted | No | Mapper fields added in `0012`, but not in RPCs. |
| `daily_amal_logs` | Yes | Yes | `user_id/local_date`, `user_id/tracker_item_id`, updated/deleted | No | Needs FK/remote id enforcement in push RPC. |
| `dhikr_logs` | Yes | Yes | `user_id/log_date`, `user_id/tracker_item_id/log_date`, updated/deleted | No | Relationship alignment added in `0012`/`0013`. |
| `reading_logs` | Yes | Yes | `user_id/log_date`, `user_id/tracker_item_id/log_date`, updated/deleted | No | Relationship alignment added in `0012`/`0013`. |
| `reflection_logs` | Yes | Yes | `user_id/log_date`, `user_id/tracker_item_id/log_date`, updated/deleted | No | Sensitive/private table; keep privacy tests. |
| `kaza_trackers` | Yes | Yes | `user_id`, updated/deleted | No | Unique `(user_id, prayer_name)`. |
| `kaza_logs` | Yes | Yes | `user_id/log_date`, `user_id/prayer_name`, `user_id/prayer_name/log_date` | No | No unique `(user_id, prayer_name, log_date)` in initial migration; local has unique `prayer_name, log_date`. |
| `reminder_categories` | Yes | Yes | `user_id`, sort, updated/deleted | No | Mapper uses `name`, migration originally used `title`; `0012` adds name. |
| `reminder_rules` | Yes | Yes | `user_id/category_id`, updated/deleted | No | Relationship mapping columns added in `0013`. |
| `dua_user_states` | Yes | Yes | `user_id`, updated/deleted | No | Unique `(user_id, dua_id)`. |

Important SQL gap: `sync_push_v1` in `0014_phase6_push_rpc.sql` explicitly rejects every table except `app_settings`, `tracker_categories`, and `tracker_items`. `sync_pull_v1` in `0015_phase7_pull_sync.sql` and `sync_bootstrap_restore_v1` in `0016_phase8_bootstrap_restore.sql` also only emit those three tables.

## Exact Missing Pieces By Table

- `app_settings`: mostly complete; only needs Phase 9 regression coverage when all-table sync is introduced.
- `prayer_time_settings`: decide local model. Either add Drift table/repository/mapper/outbox and RPC support, or document it as stored in `app_settings` and remove it from Phase 9 table scope.
- `notification_settings`: same as prayer time settings.
- `tracker_categories`: complete locally/cloud/RPC; keep as dependency root.
- `tracker_items`: complete locally/cloud/RPC; ensure category remote id is required in cloud writes.
- `daily_amal_logs`: add Phase 9 push RPC branch, local synced/conflict applier, pull apply, bootstrap row mapper/apply, server_version trigger/index, SQL contract tests.
- `dhikr_items`: resolve cloud architecture. Current local writes use `dhikr_items` wire name but local rows live in `tracker_items`. Current Phase 6 push rejects `dhikr_items`, and cloud has a separate `dhikr_items` table whose shape does not match `TrackerItems`.
- `dhikr_logs`: same work as daily amal logs, with stable `tracker_item_remote_id` enforcement.
- `reading_items`: same architecture decision as `dhikr_items`.
- `reading_logs`: same work as daily amal logs, with stable `tracker_item_remote_id` enforcement.
- `reflection_logs`: same work as daily amal logs, with privacy/sensitivity tests.
- `kaza_trackers`: add push/pull/bootstrap/local applier/server_version.
- `kaza_logs`: add push/pull/bootstrap/local applier/server_version; decide whether to add unique cloud guard and optional kaza tracker remote relation.
- `reminder_categories`: add push/pull/bootstrap/local applier/server_version.
- `reminder_rules`: add push/pull/bootstrap/local applier/server_version and stable `category_remote_id` enforcement.
- `dua_user_states`: add push/pull/bootstrap/local applier/server_version.
- `prayer_logs`: add push/pull/bootstrap/local applier/server_version.

### Phase 9G: `dua_user_states` (Completed)

1. **`Phase6SyncTables`**: Added `SyncTableNames.duaUserStates` to the `allowed` list.
2. **`Phase7PullTables`**: Added `SyncTableNames.duaUserStates` to `allowed` set and appended it to `applyOrder`.
3. **Mappers & Appliers**:
   - Registered `DuaUserStateSyncMapper` logic.
   - Updated `BootstrapRestoreModels` and `BootstrapRestoreTableMapper` to parse and format `dua_user_states` arrays.
   - Added `_applyDuaUserState` logic to `Phase7SyncRemoteApplier`.
   - Wired `duaUserStateChanges` into `BootstrapRestoreApplicator`.
4. **Database Migration (`0020_phase9g_dua_user_states.sql`)**:
   - Added `server_version` column.
   - Added `(user_id, server_version)` index.
   - Added trigger `set_dua_user_states_server_version`.
   - Updated `sync_bootstrap_restore_v1` to extract `dua_user_states`.

### Phase 9H: `reminder_categories` and `reminder_rules` (Completed)

Status: implemented and verified on 2026-06-03.

What changed:

- Added `reminder_categories` and `reminder_rules` to push and pull table coverage.
- Push acknowledgement/conflict local apply now updates `ReminderCategories` and `ReminderRules`.
- Pull apply now handles reminder category/rule upsert and soft delete.
- Pull rule apply resolves `category_remote_id` / `reminder_category_remote_id` to the correct local reminder category row before writing local `categoryId`.
- `ReminderSyncMapper` now requires a stable category remote ID when a rule has a category; it no longer writes the local category id into the cloud relationship field.
- Bootstrap restore models, table mapper, diagnostics, and applicator now include exact `reminder_categories` and `reminder_rules` keys.
- Bootstrap restore order now applies `reminder_categories` before `reminder_rules`.
- Full bootstrap restore now enables reminder and prayer-relative alarm reconciliation.
- Pull changes for `reminder_categories` or `reminder_rules` now call the post-restore rebuilder in reminder-pull mode after local Drift apply succeeds.
- Fixed-time reminder reconciliation now cancels disabled/deleted reminders and schedules only active fixed-time reminders.
- Prayer-relative reconciliation now cancels the rolling prayer-relative window first, then schedules only active prayer-relative rules when prayer settings have a location.
- Android widgets and reminder providers are refreshed through the existing post-restore/provider invalidation path.
- Added manual verification checklist: `docs/backend/phase9h_reminders_manual_verification_checklist.md`.

Migration changes:

- Added Supabase migrations `0021_phase9h_reminders.sql` and `0022_phase9h_reminder_rpc_coverage.sql`.
- Added `server_version` support and `(user_id, server_version)` indexes for `reminder_categories` and `reminder_rules`.
- Added/normalized `reminder_rules.category_remote_id` as the stable UUID relationship to `reminder_categories(id)`.
- Kept `category_local_id` as diagnostic/local-only metadata, not as the cloud relationship.
- Reinforced authenticated RLS ownership policies for reminder tables.
- Updated `sync_phase6_row_state` coverage for reminder categories/rules.
- Added real `sync_push_v1` reminder upsert/delete handling for `reminder_categories` and `reminder_rules`, while delegating previously supported Phase 9 tables to the prior RPC body.
- Replaced `sync_pull_v1` output with combined server-version changes that include reminders.
- Replaced the two-argument `sync_bootstrap_restore_v1` output so restore includes `reminder_categories` before `reminder_rules`.

Tests added/updated:

- Mapper tests verify reminder rules use category remote UUIDs and reject missing category remote IDs.
- Pull tests verify reminder rules resolve category remote UUIDs to local category IDs and soft-deleted rules become disabled/deleted locally.
- Pull engine tests verify reminder-table changes invoke the post-pull side-effect hook after local apply.
- Bootstrap restore tests verify categories restore before rules and disabled restored rules stay disabled.
- Post-restore rebuilder tests verify full bootstrap restore invokes reminder and prayer-relative reconciliation hooks.
- Repository atomicity tests verify reminder category creation rolls back if outbox enqueue fails.
- SQL contract tests verify Phase 9H reminder schema plus actual reminder push/pull/bootstrap RPC coverage.

Verification commands:

- `flutter test test/features/sync/sync_mappers_test.dart test/core/sync/phase7_pull_sync_test.dart test/core/restore/bootstrap_restore_models_test.dart test/core/restore/bootstrap_restore_table_mapper_test.dart test/core/restore/bootstrap_restore_applicator_test.dart test/core/restore/infrastructure/supabase_bootstrap_restore_client_test.dart test/core/restore/post_restore_rebuilder_test.dart test/core/sync/syncable_repository_atomicity_test.dart test/core/sync/phase6_sync_tables_test.dart test/core/sync/sync_batcher_test.dart test/core/sync/sync_push_models_test.dart -r compact` - passed.
- `flutter test test/core/sync/backend_phase9h_sql_contract_test.dart -r compact` - passed.
- `flutter test test/architecture test/core/sync/sync_architecture_test.dart -r compact` - passed.
- `flutter analyze` - passed.
- `flutter test -r compact` - passed, 657 tests.

Remaining gaps after Phase 9H:

- `reflection_logs` still need full push/pull/bootstrap/local-applier coverage.
- `prayer_time_settings` and `notification_settings` still need a local-table-vs-`app_settings` decision.
- Supabase CLI is still not installed locally, so migration changes are verified through repository SQL contract tests rather than Supabase CLI migration tooling.

## Final Backend Phase 9 Verification

Status: completed on 2026-06-03.

Final verdict: the enabled Phase 9 sync set is verified, but Phase 9 is not fully complete for the broad "all important user-owned data" goal. It is not safe to mark Phase 9 done until reflection sync is either implemented or formally deferred, and until prayer/notification settings are documented as `app_settings`-backed or implemented as standalone sync tables.

### Files Changed During Final Verification

- Added `docs/backend/phase9_manual_smoke_checklist.md`.
- Updated `backendphase9.md` with this final verification report.

No production Dart code or SQL migrations were changed during final verification.

### Migrations Present

- `0001_core_helpers.sql`
- `0002_user_profiles.sql`
- `0003_user_devices.sql`
- `0004_phase4_01_sync_helpers.sql`
- `0005_phase4_02_settings_tables.sql`
- `0006_phase4_03_tracker_core_tables.sql`
- `0007_phase4_05_sync_operation_log.sql`
- `0008_phase4_06_rls_normalization.sql`
- `0009_phase4_07_log_tables_part1.sql`
- `0010_phase4_08_log_tables_part2.sql`
- `0011_phase4_09_kaza_and_dua_tables.sql`
- `0012_phase4_10_mapper_alignment.sql`
- `0013_phase4_11_relationship_id_alignment.sql`
- `0014_phase6_push_rpc.sql`
- `0015_phase7_pull_sync.sql`
- `0016_phase8_bootstrap_restore.sql`
- `0017_phase9_settings_definitions.sql`
- `0018_phase9_prayer_kaza.sql`
- `0019_phase9f_reading_logs.sql`
- `0020_phase9g_dua_user_states.sql`
- `0021_phase9h_reminders.sql`
- `0022_phase9h_reminder_rpc_coverage.sql`

### Code Audit Result

- UI/presentation Supabase access: passed by architecture tests. Direct Supabase clients/RPC/table reads are confined to auth, sync, restore, device registration, and backend infrastructure.
- Controller/application write bypass: passed by architecture tests for the covered syncable tables. Approved sync/restore infrastructure can write Drift during pull/bootstrap.
- Atomic local writes: covered by repository atomicity tests for critical paths including settings, daily amal, reminder rule/category, and kaza multi-row writes. Feature repository tests also cover tracker, dhikr, reading, prayer, reminder, dua, and reflection outbox writes.
- Stable remote ids: local syncable rows have `remoteId` and repositories generate/use it before enqueue.
- Stable relationships: enabled cloud payloads use stable remote UUID relationships for tracker item logs and reminder categories. Local integer ids are retained only as local/diagnostic fields.
- Bootstrap restore order: verified for categories before items/logs, dhikr items before dhikr logs, reading items before reading logs, reminder categories before reminder rules, and parent tables before dependent rows.
- Post-restore rebuild: full bootstrap restore invalidates broad providers/caches, refreshes Android widgets where available, reschedules fixed-time reminders, and reconciles prayer-relative reminder alarms. Post-pull reminder changes call the same reminder/prayer-relative reconciliation path.

### Cloud / Schema Audit Result

- RLS exists on the user-owned Phase 9 cloud tables from migrations, with ownership policies scoped to `auth.uid()` or normalized `(select auth.uid()) = user_id` policies.
- Insert/update policies include `with check` ownership guards, preventing clients from spoofing another `user_id` on direct table access.
- `sync_operation_log.operation_id` and RPC duplicate-operation checks protect push retries/idempotency.
- Required uniqueness:
  - `prayer_logs`: `unique(user_id, local_date, prayer_key)` exists.
  - `daily_amal_logs`: `unique(user_id, tracker_item_remote_id, local_date)` exists after Phase 9D.
  - `dhikr_logs`: `unique(user_id, dhikr_item_remote_id, local_date)` exists after Phase 9E.
  - `reading_logs`: `unique(user_id, tracker_item_remote_id, log_date)` exists after Phase 9F; this is equivalent to one reading log per item/day.
  - `dua_user_states`: `unique(user_id, dua_id)` exists; `dua_id` is the stable local dua content key.
- Required indexes: user ownership, server-version cursor, date, and relationship indexes exist for enabled sync tables based on migrations and SQL contract tests.

### Table-By-Table Sync Coverage Matrix

| Area | Local write/outbox | Push allowlist/local apply | Pull apply | Bootstrap restore | Cloud schema/RPC | Final status |
| --- | --- | --- | --- | --- | --- | --- |
| `app_settings` | Yes | Yes | Yes | Yes | Yes | Verified. Prayer/notification preferences currently flow through this table as keys. |
| `prayer_time_settings` | No standalone Drift table | No standalone sync | No standalone sync | No standalone sync | Cloud table exists | Not complete as standalone; current app stores prayer time settings in `app_settings`. |
| `notification_settings` | No standalone Drift table | No standalone sync | No standalone sync | No standalone sync | Cloud table exists | Not complete as standalone; current app stores notification-related preferences in `app_settings`/reminders. |
| `tracker_categories` | Yes | Yes | Yes | Yes | Yes | Verified. |
| `tracker_items` | Yes | Yes | Yes | Yes | Yes | Verified. Includes logical `dhikr_items` and `reading_items` definitions via sectioned tracker items locally. |
| `prayer_logs` | Yes for user edits | Yes | Yes | Yes | Yes | Verified. Some system-generated maintenance remains intentionally local unless user-edited/pending. |
| `daily_amal_logs` | Yes | Yes | Yes | Yes | Yes | Verified with stable `tracker_item_remote_id`. |
| `dhikr_items` | Yes through `tracker_items` | Yes | Yes | Yes | Cloud table plus local sectioned tracker strategy | Verified for current strategy, but cloud/local definition-table mismatch remains a design risk. |
| `dhikr_logs` | Yes | Yes | Yes | Yes | Yes | Verified as final-state upsert, not additive events. |
| `reading_items` | Yes through `tracker_items` | Yes | Yes | Yes | Cloud table plus local sectioned tracker strategy | Verified for current strategy, but cloud/local definition-table mismatch remains a design risk. |
| `reading_logs` | Yes | Yes | Yes | Yes | Yes | Verified with stable `tracker_item_remote_id`. |
| `kaza_trackers` | Yes | Yes | Yes | Yes | Yes | Verified. |
| `kaza_logs` | Yes | Yes | Yes | Yes | Yes | Verified with `unique(user_id, prayer_name, log_date)`. |
| `reminder_categories` | Yes | Yes | Yes | Yes | Yes | Verified. |
| `reminder_rules` | Yes | Yes | Yes | Yes | Yes | Verified with stable `category_remote_id` and post-restore rescheduling. |
| `dua_user_states` | Yes | Yes | Yes | Yes | Yes | Verified. Global dua content is not uploaded per user. |
| `reflection_logs` | Yes locally and mapper privacy tests pass | No live push allowlist | No live pull allowlist | Not in restore model | Cloud table exists | Not complete. Security audit says safe to proceed, but live sync remains deferred. |

### Automated Verification Commands

- `supabase --version` - failed; Supabase CLI is not installed locally.
- `flutter analyze` - passed; no issues found.
- `flutter test test/features/sync/sync_mappers_test.dart test/core/sync/syncable_repository_atomicity_test.dart test/core/sync/sync_batcher_test.dart test/core/sync/sync_push_models_test.dart test/core/sync/phase6_manual_push_controller_test.dart test/core/sync/phase7_pull_sync_test.dart test/core/restore/bootstrap_restore_models_test.dart test/core/restore/bootstrap_restore_table_mapper_test.dart test/core/restore/bootstrap_restore_applicator_test.dart test/core/restore/infrastructure/supabase_bootstrap_restore_client_test.dart test/core/restore/post_restore_rebuilder_test.dart test/core/sync/backend_phase6_sql_contract_test.dart test/core/sync/backend_phase7_sql_contract_test.dart test/core/sync/backend_phase8_sql_contract_test.dart test/core/sync/backend_phase9d_sql_contract_test.dart test/core/sync/backend_phase9e_sql_contract_test.dart test/core/sync/backend_phase9h_sql_contract_test.dart -r compact` - passed, 152 tests.
- `flutter test test/architecture test/core/sync/sync_architecture_test.dart -r compact` - passed, 25 tests.
- `flutter test -r compact` - passed, 657 tests.

Security/RLS verification is currently by architecture tests, SQL contract tests, and migration audit. There is no live Supabase RLS integration test in this repository because the Supabase CLI/local stack is unavailable.

### Manual Tests Still Needed

Use `docs/backend/phase9_manual_smoke_checklist.md`.

- Settings restore on device/emulator.
- Tracker/category/item/daily completion restore.
- Prayer history restore and duplicate check.
- Dhikr final-state retry/idempotency check against Supabase.
- Reading progress restore.
- Kaza totals/history restore.
- Reminder restore plus actual Android alarm reschedule/trigger.
- Dua state restore with no per-user upload of global dua content.
- Reflection restore only after live reflection sync is implemented.

### Unresolved Risks

- `reflection_logs` contain sensitive private text and remain outside live Phase 9 sync despite passing mapper/logging privacy tests.
- `prayer_time_settings` and `notification_settings` exist in Supabase but not as standalone local sync tables; this should be documented as intentional `app_settings` key/value sync or implemented separately.
- `dhikr_items` and `reading_items` cloud tables coexist with local sectioned `tracker_items`; current tests verify the chosen compatibility path, but the product should eventually settle on one canonical definition model.
- SQL migrations are verified by static/contract tests only; no local Supabase migration apply or RLS runtime test was possible without the CLI.

### Phase 10 Readiness

Do not mark Phase 9 fully complete yet.

It is safe to start Phase 10 conflict handling for the currently enabled table set, but not safe to declare Phase 9 complete or freeze the sync surface until one of these is done:

1. Implement Phase 9I for `reflection_logs`, or formally defer reflection sync from Phase 9.
2. Decide and document whether prayer time and notification settings are intentionally `app_settings`-backed, or add standalone local sync tables for the existing cloud tables.

## Recommended Implementation Order

1. Define the Phase 9 table set and dependency order in code, replacing `Phase6SyncTables`/`Phase7PullTables` usage where the live engine should now support all important tables.
2. Add `server_version`, triggers, and `(user_id, server_version)` indexes for every Phase 9 cloud table.
3. Expand `sync_push_v1` table validation and upsert/delete branches for low-risk independent tables first: `prayer_logs`, `kaza_trackers`, `kaza_logs`, `dua_user_states`.
4. Add relationship-dependent push branches: `reminder_categories`, `reminder_rules`, then tracker item/log tables.
5. Resolve `dhikr_items` and `reading_items` cloud strategy before enabling their wire names in backend RPCs. Prefer one canonical definitions table if local Drift keeps using `tracker_items`.
6. Expand `Phase6SyncLocalApplier` or rename it to a generic local push-result applier and add all Phase 9 table updates.
7. Expand `sync_pull_v1`, `SyncPullChange` allowed tables, and `Phase7SyncRemoteApplier` in dependency order.
8. Expand bootstrap restore RPC, models, table mapper, applicator, and post-restore rebuild flags.

### Security Audit (Reflection Logs)
- [x] Completed pre-sync security and privacy audit for `reflection_logs`. RLS, payload validation, and logging safety verified. Safe to proceed when scheduled.
9. Add SQL contract tests and repository/engine integration tests before manual verification.

## Exact Files That Need Modification

Core sync:

- `lib/core/sync/domain/phase6_sync_tables.dart`
- `lib/core/sync/domain/phase7_pull_tables.dart`
- `lib/core/sync/domain/sync_push_models.dart`
- `lib/core/sync/domain/sync_pull_models.dart`
- `lib/core/sync/application/sync_batcher.dart`
- `lib/core/sync/application/phase6_manual_push_controller.dart`
- `lib/core/sync/data/phase6_sync_local_applier.dart`
- `lib/core/sync/data/phase7_sync_remote_applier.dart`
- `lib/core/sync/data/bootstrap_restore_table_mapper.dart`
- `lib/core/sync/data/bootstrap_restore_applicator.dart`
- `lib/core/restore/domain/bootstrap_restore_models.dart`
- `lib/core/restore/infrastructure/supabase_bootstrap_restore_client.dart`
- `lib/core/restore/domain/post_restore_rebuilder.dart`
- `lib/core/restore/application/post_restore_rebuilder_provider.dart`

Mappers/repositories to harden relationship identity:

- `lib/src/features/tracker/data/sync/tracker_sync_mapper.dart`
- `lib/src/features/tracker/data/sync/daily_amal_sync_mapper.dart`
- `lib/src/features/tracker/data/sync/dhikr_sync_mapper.dart`
- `lib/src/features/tracker/data/sync/reading_sync_mapper.dart`
- `lib/src/features/tracker/data/sync/reflection_sync_mapper.dart`
- `lib/src/features/reminders/data/sync/reminder_sync_mapper.dart`
- `lib/src/features/tracker/data/tracker_repository.dart`
- `lib/src/features/reminders/data/reminder_repository.dart`

Supabase migrations:

- Add a new migration after `supabase/migrations/0016_phase8_bootstrap_restore.sql`.
- The new migration should extend `server_version`, `sync_push_v1`, `sync_pull_v1`, and `sync_bootstrap_restore_v1` for Phase 9 tables.

Optional local schema decision files:

- `lib/src/core/database/tables/settings_tables.dart` if adding local `PrayerTimeSettings` or `NotificationSettings`.
- `lib/src/core/database/app_database.dart` if adding local tables or increasing schema version.
- New mapper/repository files if standalone settings tables are chosen.

## Tests To Add

Core engine and RPC contract:

- `test/core/sync/phase9_sync_tables_test.dart`
- `test/core/sync/backend_phase9_sql_contract_test.dart`
- `test/core/sync/phase9_push_sync_test.dart`
- `test/core/sync/phase9_pull_sync_test.dart`
- `test/core/restore/phase9_bootstrap_restore_models_test.dart`
- `test/core/restore/phase9_bootstrap_restore_table_mapper_test.dart`
- `test/core/restore/phase9_bootstrap_restore_applicator_test.dart`
- `test/core/restore/infrastructure/phase9_supabase_bootstrap_restore_client_test.dart`

Repository atomicity:

- Extend `test/core/sync/syncable_repository_atomicity_test.dart` for `tracker_categories`, `tracker_items`, `dhikr_logs`, `reading_logs`, `reflection_logs`, `reminder_categories`, and `dua_user_states`.

Relationship identity:

- Extend `test/features/sync/sync_mappers_test.dart` to fail when required parent remote IDs are missing for cloud FK payloads.
- Add repository-level assertions that daily amal, dhikr, reading, reflection, reminder rule, and tracker item payloads use remote UUIDs in FK fields.

Feature table coverage:

- Extend existing feature tests: `prayer_repository_test.dart`, `tracker_repository_test.dart`, `dhikr_sync_test.dart`, `reading_sync_test.dart`, `reflection_sync_test.dart`, `kaza_sync_test.dart`, `reminder_repository_test.dart`, `dua_repository_test.dart`, `settings_sync_test.dart`.

Post-restore:

- Extend `test/core/restore/post_restore_rebuilder_test.dart` for reminder rescheduling once `reminder_rules` are restored.

## Risks

- Enabling outbox rows before the cloud RPC accepts them will cause sync failures because current pending rows may include Phase 9 table names while `sync_push_v1` rejects them.
- Mapper fallback to local IDs can silently corrupt cloud relationship identity if any future code calls the mapper without resolving parent remote IDs.
- `dhikr_items` and `reading_items` have a mismatch: local Drift represents them as filtered `tracker_items`, while cloud migrations created standalone tables. Phase 9 should resolve this before backend enablement.
- `reflection_logs` contain sensitive/private user content; sync, restore, logs, diagnostics, and tests must avoid leaking note/content payloads.
- Bootstrap restore table clearing must be dependency ordered to avoid local FK failures and stale child rows.
- Post-restore reminder rescheduling should not be turned on until restored `reminder_rules` are complete and local notification services can safely reschedule from Drift.

## What Was Done In This Audit

- Audited Drift table definitions under `lib/src/core/database/tables/`.
- Audited local sync table registry/mapping under `lib/core/sync/domain/` and `lib/src/core/sync/`.
- Audited repository write paths for settings, tracker, prayer, kaza, reminders, and dua.
- Audited sync mappers for all requested Phase 9 tables.
- Audited current SyncEngine push, pull, local apply, bootstrap restore, and post-restore rebuild paths.
- Audited Supabase migrations `0005` through `0016` for cloud tables, RLS, indexes, server cursor support, and RPC scope.
- Audited existing tests to identify current coverage and missing Phase 9 tests.
- Created this readiness report only; no production code or SQL behavior was changed.
