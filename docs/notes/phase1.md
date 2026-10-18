# Backend Phase 1 - Local Sync Foundation

This phase prepares the local Drift database for future sync while keeping the app fully local-first.

No Supabase, auth, backend API calls, push sync, or pull sync were added in Phase 1. App screens continue to read from Drift and local repositories only.

## Implemented Scope

### Drift Sync Columns

Standard sync columns were added to syncable user-owned tables:

- `remoteId`
- `userId`
- `syncStatus`
- `createdAt`
- `updatedAt`
- `deletedAt`
- `version`
- `lastSyncedAt`
- `sourceDeviceId`

New rows receive local sync defaults:

- `remoteId`: locally generated UUID
- `userId`: nullable for the pre-auth phase
- `syncStatus`: `pending`
- `createdAt` and `updatedAt`: current UTC timestamp
- `deletedAt`: null
- `version`: `1`
- `lastSyncedAt`: null
- `sourceDeviceId`: nullable on insert, backfilled during migration where possible

### Syncable Tables Covered

The Phase 1 sync foundation covers:

- `prayer_logs`
- `tracker_categories`
- `tracker_items`
- `daily_amal_logs`
- `dhikr_logs`
- `reading_logs`
- `gunah_logs` as the local storage equivalent for `reflection_logs`
- `kaza_trackers`
- `kaza_logs`
- `reminder_categories`
- `reminder_rules`
- `dua_user_states`
- `app_settings`

Existing user-owned persistent intelligence/event tables were also prepared:

- `tracker_action_events`
- `home_recommendation_events`
- `habit_insight_cache`
- `smart_reminder_events`

### Logical Sync Table Mapping

Some backend wire names do not map one-to-one to physical Drift tables. Phase 1 now documents and enforces those mappings in `LocalSyncTableMappings`:

- `dhikr_items -> tracker_items` with `section = dhikr`
- `reading_items -> tracker_items` with `section = reading`
- `reflection_logs -> gunah_logs`

No duplicate local tables were created.

### Sync Outbox

Added `sync_outbox` as the local queue table for future sync operations.

Fields include:

- `id`
- `operationId`
- `tableName`
- `recordRemoteId`
- `operationType`
- `payloadJson`
- `baseVersion`
- `createdAt`
- `attemptCount`
- `lastAttemptAt`
- `status`
- `errorMessage`

Added outbox helper methods for:

- inserting operations
- reading pending operations
- counting pending operations
- counting failed operations
- counting conflict operations

Allowed operation types:

- `upsert`
- `delete`

Outbox operation statuses are separated from row sync statuses and limited to:

- `pending`
- `syncing`
- `synced`
- `failed`
- `conflict`

Legacy row-level statuses such as `local_only`, `pending_create`, `pending_update`, and `pending_delete` are not used by outbox helpers.

### Sync Metadata

Added `sync_metadata` for local sync-related key/value state.

Supported metadata keys include:

- `device_id`
- `current_user_id`
- `last_pull_cursor`
- `last_full_restore_at`
- `last_push_at`
- `last_sync_success_at`
- `schema_version`

Added metadata helper methods for:

- reading one value
- setting one value
- removing one value
- reading all metadata

### Stable Device ID

Implemented `SyncDeviceIdService`.

Device ID lookup order is:

1. `sync_metadata.device_id`
2. local app-support file storage
3. generate a new UUID v4

When a device ID exists in one storage location but not the other, the service repairs the missing mirror:

- metadata value is mirrored to local storage
- local storage value is mirrored to metadata
- newly generated values are stored in both places

The local file mirror is implemented by `FileSyncDeviceIdLocalStore`.

### Remote ID Generation

Implemented local UUID generation for sync identities.

Every new syncable row receives a stable locally generated `remoteId`. Existing rows with missing or empty `remoteId` are backfilled during migration.

### Migration

Drift schema version changed from `15` to `16`.

The migration:

- creates `sync_outbox` if missing
- creates `sync_metadata` if missing
- adds missing sync columns to syncable tables
- preserves existing user data
- avoids destructive table drops or hard deletes
- backfills missing or empty `remoteId` with UUIDs
- backfills missing or legacy sync status values to `pending`
- backfills missing `createdAt` and `updatedAt` with current UTC time
- backfills missing or invalid `version` to `1`
- backfills missing `sourceDeviceId` using the stable migration device ID

Existing valid timestamps and soft-delete markers are preserved.

### Tests

Phase 1 tests cover:

- `sync_metadata` read, write, update, remove, and list behavior
- stable device ID generation and persistence
- device ID mirroring between metadata and local storage
- `sync_outbox` insert defaults
- outbox status separation from record statuses
- logical wire-name to local table mapping
- representative syncable table defaults
- schema `15 -> 16` migration and backfill behavior
- `sourceDeviceId` backfill during migration

## Verification

The following commands were run successfully:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

`build_runner` completed successfully. It reported an existing Drift warning around `default` identifiers in the reminder notification service, but code generation completed and the full analyzer and test suite passed.

## Phase 2 Boundaries

The following work is intentionally left for Phase 2:

- enforce repository write discipline for every local mutation
- enqueue every create, update, and soft delete into `sync_outbox`
- normalize row-level sync statuses across repositories
- implement push sync
- implement pull sync
- add Supabase
- add Supabase Auth
- add backend API calls
- resolve server conflict handling
- connect sync state to user-facing settings or diagnostics
