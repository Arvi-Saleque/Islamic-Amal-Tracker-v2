# Backend Phase 2 Audit: Repository Write Discipline

## Scope

Backend Phase 2 is a report-only audit. No runtime implementation, schema,
Supabase integration, or generated Drift file was changed in this step.

The required architecture remains:

```text
UI -> controller/provider -> repository -> local Drift transaction
                                  |-> local row mutation
                                  `-> sync_outbox enqueue
```

Every syncable local mutation must write the local row and enqueue its
`sync_outbox` operation atomically in the same Drift transaction.

## Audit Method

The handwritten Dart files under `lib/` were searched for:

- `insert`, `insertAll`, `insertOnConflictUpdate`
- `update`, `delete`, `into`
- `write`, `replace`, `batch`, `transaction`
- `customStatement`, `customUpdate`
- `AppDatabase`, `appDatabaseProvider`, DAO references, and direct table access

Generated `lib/src/core/database/app_database.g.dart` output was inspected as
generated Drift plumbing and excluded from the handwritten write-path report.

## Classification Legend

| Code | Meaning |
| --- | --- |
| A | Already repository-owned and safe. |
| B | Repository-owned but missing atomic `sync_outbox` enqueue. |
| C | UI/controller/notifier/service writes directly to Drift and must be refactored. |
| D | Local-only cache or infrastructure write; do not enqueue for backend sync. |
| E | Unclear or risky; handle conservatively before enabling sync. |

## Executive Findings

1. `SyncOutboxWriter` and `SyncOutboxDao` exist, but no feature mutation calls
   `SyncOutboxWriter.enqueueUpsert()` or `enqueueDelete()`.
2. There are currently no category A feature writes for the required syncable
   tables. Repository-owned paths are category B because they set
   `syncStatus` but do not enqueue an outbox operation.
3. Most normal prayer, tracker, kaza, dua, reminder, and user-setting mutations
   are already repository-owned. Their main Phase 2 work is transaction and
   outbox wiring.
4. Reminder services, a reminder application controller, demo seeding, startup
   seeds, and snapshot backfills still mutate syncable tables outside the
   intended write boundary.
5. `app_settings` is syncable as a table, but several keys are device-local
   scheduling or migration markers. A key policy is required before wiring
   `app_settings` outbox writes.
6. Logical `dhikr_items` and `reading_items` are stored in local
   `tracker_items` rows distinguished by `section`. Outbox routing must use
   `LocalSyncTableMappings.logicalWireNameForTrackerSection()`.
7. Logical `reflection_logs` are stored locally in `gunah_logs`. Outbox routing
   must emit the wire table name `reflection_logs`.

## Required Syncable Write Paths

### Prayer Logs

| File path | Method/function name | Table affected | Current caller layer | Syncable | Enqueues outbox now | Class | Required change | Risk |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `lib/src/features/prayer/data/prayer_repository.dart` | `ensurePrayerLogsForDate` | `prayer_logs` | Repository bootstrap called by providers and widget sync service | Yes | No | B | Wrap batch mutation and one outbox upsert per inserted or changed row in one transaction. Preserve idempotency. | High |
| `lib/src/features/prayer/data/prayer_repository.dart` | `updateFardStatus` | `prayer_logs` | Repository | Yes | No | B | Atomically update row and enqueue upsert using the row `remoteId`. | High |
| `lib/src/features/prayer/data/prayer_repository.dart` | `markElapsedPendingPrayerPartsMissed` | `prayer_logs` | Repository auto-maintenance called by provider | Yes | No | B | Atomically enqueue each auto-updated row. Keep automatic missed-state changes distinguishable in payload metadata if needed. | High |
| `lib/src/features/prayer/data/prayer_repository.dart` | `updateSunnahBeforeStatus`, `updateSunnahAfterStatus`, `updateWitrStatus`, `updateNote`, `updateJumuahStatus` | `prayer_logs` | Repository | Yes | No | B | Route all updates through one repository helper that performs row update plus outbox upsert transactionally. | High |

### Tracker Categories And Items

| File path | Method/function name | Table affected | Current caller layer | Syncable | Enqueues outbox now | Class | Required change | Risk |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `lib/src/features/tracker/data/tracker_repository_categories.dart` | `createCategory`, `updateCategory` | `tracker_categories` | Repository | Yes | No | B | Atomically mutate local row and enqueue wire-table `tracker_categories` upsert. | Medium |
| `lib/src/features/tracker/data/tracker_repository_categories.dart` | `archiveCategory` | `tracker_categories`, `tracker_items` | Repository | Yes | No | B | Keep category and child-item archive changes in one transaction and enqueue soft-delete operations for every affected row. Resolve each child item's logical wire name from its section. | High |
| `lib/src/features/tracker/data/tracker_repository_items.dart` | `createTrackerItem`, `updateTrackerItem`, `archiveTrackerItem`, `updateRoutineSlot` | `tracker_items`; logical `tracker_items`, `dhikr_items`, or `reading_items` | Repository | Yes | No | B | Add transactional upsert/delete enqueue and section-aware wire-table routing. | High |
| `lib/src/features/tracker/data/tracker_repository_routines.dart` | `updateTrackerItemRoutineSlot` | `tracker_items`; logical partition depends on `section` | Repository | Yes | No | B | Consolidate with the item update helper and enqueue a section-aware upsert. | Medium |
| `lib/src/features/reminders/data/reminder_repository_tracker_flags.dart` | `_setTrackerItemReminderFlag` | `tracker_items`; logical partition depends on `section` | Repository helper | Yes | No | B | Enqueue tracker-item upsert in the enclosing reminder transaction. | High |

### Tracker Logs

| File path | Method/function name | Table affected | Current caller layer | Syncable | Enqueues outbox now | Class | Required change | Risk |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `lib/src/features/tracker/data/tracker_repository_daily_amal.dart` | `setDailyAmalCompletion`, `setDailyAmalProgress` | `daily_amal_logs` | Repository | Yes | No | B | Atomically insert/update and enqueue `daily_amal_logs` upsert. Include action-event side effects in the transaction decision. | High |
| `lib/src/features/tracker/data/tracker_repository_dhikr.dart` | `addDhikrCount`, `setDhikrCount` | `dhikr_logs` | Repository | Yes | No | B | Atomically insert/update and enqueue `dhikr_logs` upsert. Counter conflict policy must be confirmed before backend push work. | High |
| `lib/src/features/tracker/data/tracker_repository_reading.dart` | `setReadingProgress` | `reading_logs` | Repository | Yes | No | B | Atomically insert/update and enqueue `reading_logs` upsert. | High |
| `lib/src/features/tracker/data/tracker_repository_reflection.dart` | `setGunahReflection` | Local `gunah_logs`; wire `reflection_logs` | Repository | Yes, sensitive content | No | B | Atomically insert/update and enqueue using wire name `reflection_logs`. Preserve private-content handling. | High |

### Kaza

| File path | Method/function name | Table affected | Current caller layer | Syncable | Enqueues outbox now | Class | Required change | Risk |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `lib/src/features/prayer/data/kaza_repository.dart` | `ensureKazaTrackersExist` | `kaza_trackers` | Repository bootstrap | Yes | No | E | Decide whether system-created empty tracker rows are synced or reconstructed locally. Then add the corresponding atomic policy. | Medium |
| `lib/src/features/prayer/data/kaza_repository.dart` | `setPendingCount`, `setDailyTarget` | `kaza_trackers` | Repository | Yes | No | B | Atomically update and enqueue `kaza_trackers` upsert. | Medium |
| `lib/src/features/prayer/data/kaza_repository.dart` | `incrementKaza`, `decrementKaza` | `kaza_logs`, `kaza_trackers` | Repository | Yes | No | B | Extend existing transactions to enqueue both affected records atomically. | High |

### Reminders

| File path | Method/function name | Table affected | Current caller layer | Syncable | Enqueues outbox now | Class | Required change | Risk |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `lib/src/features/reminders/data/reminder_category_repository.dart` | `createReminderCategory`, `softDeleteReminderCategory` | `reminder_categories` | Repository | Yes | No | B | Atomically enqueue upsert or soft-delete operation and set sync metadata consistently. | Medium |
| `lib/src/features/reminders/data/reminder_category_repository.dart` | `ensureDefaultReminderCategories` | `reminder_categories` | Repository bootstrap | Yes | No | E | Decide whether default categories are cloud records or local templates before enqueuing them. | Medium |
| `lib/src/features/reminders/data/reminder_repository_save_fixed_time.dart` | `saveFixedTimeReminder`, `_softDeleteDuplicateReminderRules` | `reminder_rules`, sometimes `tracker_items` | Repository | Yes | No | B | Extend current transaction to enqueue reminder upserts, duplicate soft deletes, and tracker flag updates atomically. | High |
| `lib/src/features/reminders/data/reminder_repository_save_prayer_relative.dart` | `savePrayerRelativeReminder` | `reminder_rules`, sometimes `tracker_items` | Repository | Yes | No | B | Extend current transaction to enqueue reminder and tracker-item mutations atomically. | High |
| `lib/src/features/reminders/data/reminder_repository_disable.dart` | `disableReminderForTarget`, `repairDuplicateReminderRules` | `reminder_rules`, sometimes `tracker_items` | Repository | Yes | No | B | Enqueue all changed rules and any tracker-item flag update in the existing transaction. | High |
| `lib/src/features/reminders/data/smart_reminder_engine.dart` | `_acceptPreset` follow-up `db.update(...)` blocks | `reminder_rules` | Service/engine writes directly after repository save | Yes | No | C | Move `deliveryMode`, `titleKey`, and `descriptionKey` into reminder repository input so the save and outbox enqueue are one transaction. | High |
| `lib/src/features/reminders/data/reminder_notification_service.dart` | `verifyCoreReminders` | `reminder_rules` | Notification service startup repair | Yes | No | E | Move database repair into a repository/maintenance boundary. Decide whether core rules are local templates or syncable user records, then enqueue only the chosen cloud-visible changes. | High |

### Dua State

| File path | Method/function name | Table affected | Current caller layer | Syncable | Enqueues outbox now | Class | Required change | Risk |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `lib/src/features/dua/data/dua_repository.dart` | `setFavorite`, `setPersonalNote`, `_upsertUserState` | `dua_user_states` | Repository | Yes | No | B | Atomically insert/update and enqueue `dua_user_states` upsert. Treat personal notes as user content. | High |

### App Settings: User-Visible Values

`app_settings` is a required syncable table, but it mixes user preferences with
device-local operational markers. Do not wire one blanket sync rule.

| File path | Method/function name | Table affected | Current caller layer | Syncable | Enqueues outbox now | Class | Required change | Risk |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `lib/src/core/localization/locale_controller.dart` | `LocaleSettingsRepository.setLocaleCode`, `clearLocaleCode` | `app_settings` key `app.locale` | Repository colocated with controller | Yes | No | B | Add shared settings repository helper with atomic upsert/soft-delete enqueue. Avoid physical delete for syncable settings. | Medium |
| `lib/src/core/theme/theme_controller.dart` | `ThemeSettingsRepository.setThemeName` | `app_settings` key `app.theme` | Repository colocated with controller | Yes | No | B | Route through atomic settings helper. | Low |
| `lib/src/core/time_picker/time_picker_style_controller.dart` | `TimePickerStyleSettingsRepository.setStyle` | `app_settings` key `time_picker_style` | Repository colocated with controller | Yes | No | B | Route through atomic settings helper. | Low |
| `lib/src/features/onboarding/data/onboarding_repository.dart` | `setCompleted`, `setSetupMode`, `reset` | `app_settings` keys `onboarding.*` | Repository | Likely yes | No | E | Confirm whether onboarding completion and setup mode restore across devices. If yes, enqueue through settings helper; otherwise mark as local-only by policy. | Medium |
| `lib/src/features/prayer/data/prayer_settings_repository.dart` | `setJumuahTrackingEnabled`, `savePrayerTimeSettings`, `savePrayerLocation` | `app_settings` keys `prayer.*` | Repository | Likely yes | No | B | Route each key mutation through transactional settings helper and enqueue each cloud-visible key. Batch writes must enqueue atomically. | High |
| `lib/src/features/prayer/data/jamaah_settings_repository.dart` | `saveRegularTime`, `saveOverrideTime`, `clearOverrides` | `app_settings` keys `prayer.jamaah.*` | Repository | Likely yes | No | B | Replace physical deletes with policy-aware soft deletes and enqueue all user-visible changes atomically. | High |
| `lib/src/features/reminders/application/strong_alarm_readiness_controller.dart` | `StrongAlarmReliabilityPreferencesController._saveBool` | `app_settings` keys `strong_alarm_*` | Application controller direct Drift write | Unclear | No | C/E | Move persistence behind settings repository. Decide whether preferences are user-portable or device-local before outbox wiring. | Medium |

## Device-Local App Settings

These rows currently live in `app_settings`, but their meaning is device-local.
They should not be uploaded merely because the physical table is syncable.

| File path | Method/function name | Table affected | Current caller layer | Syncable | Enqueues outbox now | Class | Required change | Risk |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `lib/src/features/prayer/data/notifications/prayer_notification_reschedule_service.dart` | `_saveLastWindowDay`, `clearPrayerWindowDayForRetry` | `app_settings` key `prayer.notify.last_window_day` | Scheduler service | No, device scheduling marker | No | D | Keep local-only. Prefer dedicated local metadata storage or an explicit settings-key exclusion policy. | Low |
| `lib/src/features/reminders/data/reminder_notification_service.dart` | `markBeepChannelMigrationV5Done`, `markDefaultSoundChannelMigrationV6Done` | `app_settings` notification-channel migration keys | Notification service | No, device migration marker | No | D | Keep local-only. Prefer dedicated local metadata storage or an explicit settings-key exclusion policy. | Low |
| `lib/src/features/reminders/data/smart_reminder_engine.dart` | `setSuggestionState`, `setRemindLaterUntil` | `app_settings` keys `smart_suggestion.*` | Service/engine | Unclear | No | E | Decide whether suggestion dismissal and remind-later timestamps should roam across devices. Route through a policy-aware repository either way. | Medium |

## Bootstrap, Migration, And Repair Writes

These paths mutate required syncable tables but are not ordinary user
mutations. They must be deliberately separated from user-driven outbox writes.

| File path | Method/function name | Table affected | Current caller layer | Syncable | Enqueues outbox now | Class | Required change | Risk |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `lib/src/core/database/seeds/tracker_category_seed.dart` | `_seedTrackerCategories` | `tracker_categories` | Database startup seed | Table is syncable | No | E | Treat default rows as local templates or define explicit bootstrap sync behavior. Do not blindly upload defaults. | High |
| `lib/src/core/database/seeds/core_reminders_seed.dart` | `_seedCoreReminders` | `reminder_rules` | Database startup seed | Table is syncable | No | E | Treat core reminders as local templates or define explicit bootstrap sync behavior. Reconcile with `verifyCoreReminders`. | High |
| `lib/src/features/stats/data/april_2026_demo_seed.dart` | `seedApril2026DemoData`, `_ensureTrackerItems`, `_ensureKazaTrackers`, `_seedPrayerLogs`, `_seedAmalLogs`, `_seedDhikrLogs`, `_seedReadingLogs`, `_seedReflectionLogs`, `_seedKazaLog` | `tracker_items`, `kaza_trackers`, `prayer_logs`, `daily_amal_logs`, `dhikr_logs`, `reading_logs`, local `gunah_logs`, `kaza_logs` | Debug seed service triggered by settings UI | Yes | No | E | Gate demo rows from cloud sync or rewrite seed through repositories with an explicit demo-data policy. Never silently upload debug fixtures. | High |
| `lib/src/features/stats/data/stats_snapshot_backfill_service.dart` | `backfillMissingSnapshots`, `_backfillTrackerSnapshots` | `daily_amal_logs`, `dhikr_logs`, `reading_logs`, local `gunah_logs` | Stats repair service | Yes | No | E | Decide whether derived snapshot repair is local-only normalization or a cloud-visible row update. If cloud-visible, enqueue changed rows after repair. | High |
| `lib/src/core/database/app_database.dart` | migration `from < 8`, `from < 9`, `from < 14`, `from < 16`; `_backfillTrackerLogSnapshots`, `_backfillStatsCalendarSnapshots`, `_backfillSyncFoundationRows`, `_backfillRemoteIds` | Required syncable tables and intelligence tables | Drift schema migration | Mixed | No | E | Keep schema migration separate from normal repositories. Define a one-time post-migration outbox bootstrap policy rather than enqueuing row-by-row from migration code. | High |

## Local-Only And Infrastructure Writes

| File path | Method/function name | Table affected | Current caller layer | Syncable | Enqueues outbox now | Class | Required change | Risk |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `lib/src/core/sync/sync_outbox_dao.dart` | `insertOperation` | `sync_outbox` | Sync infrastructure DAO | No; it is the queue itself | N/A | A/D | Keep as storage-level DAO. Inject writer into syncable repositories. | Low |
| `lib/src/core/sync/sync_metadata_dao.dart` | `setValue`, `removeValue` | `sync_metadata` | Sync infrastructure DAO | No | N/A | D | Keep local-only. | Low |
| `lib/src/core/database/seeds/prayer_seed.dart` | `_seedPrayerDefinitions` | `prayer_definitions` | Database startup seed | No, bundled reference data | No | D | Keep local-only. | Low |
| `lib/src/core/database/seeds/dua_category_seed.dart` | `_seedDuaCategories` | `dua_categories` | Database startup seed | No, bundled reference data | No | D | Keep local-only. | Low |
| `lib/src/core/database/seeds/dua_entry_seed.dart` | `_seedDuaEntries` | `dua_entries` | Database startup seed | No, bundled reference data | No | D | Keep local-only. | Low |
| `lib/src/features/prayer/data/prayer_time_cache.dart` | `savePrayerTimes` | `prayer_time_caches` | Cache repository | Optional cache only | No | D | Keep local-only and rebuildable. | Low |
| `lib/src/features/home/data/habit_insight_cache_repository.dart` | `upsertInsight`, `deleteExpiredInsights`, `clearInsightsForDate` | `habit_insight_cache` | Cache repository | Optional later cache | No | D | Keep out of Phase 2 required writes. Confirm long-term restore strategy later. | Low |

The scan also matched `File.delete()` in
`lib/src/features/reminders/data/reminder_notification_service.dart`. That is a
pending-action file cleanup, not a Drift table mutation.

## Additional Intelligence Writes Outside The Required MVP List

These tables are not part of the requested required-table implementation pass,
but the scan found write paths with sync-like columns. Their backend policy is
not settled consistently.

| File path | Method/function name | Table affected | Current caller layer | Syncable | Enqueues outbox now | Class | Required change | Risk |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `lib/src/features/tracker/data/tracker_action_event_repository.dart` | `recordAction`, `deleteOldActionEventsOlderThan` | `tracker_action_events` | Repository | Unclear; included in sync-foundation migration but absent from required mapping | No | E | Decide local analytics versus optional cloud sync. Do not wire accidentally through required MVP work. | Medium |
| `lib/src/features/home/data/home_recommendation_event_repository.dart` | `recordShown`, `markCompletedAfter`, `_writeLifecycleUpdate` | `home_recommendation_events` | Repository | Unclear; migration adds sync columns but registry uses different optional concept name | No | E | Align registry, wire name, and restore policy before enabling sync. | Medium |
| `lib/src/features/reminders/data/smart_reminder_event_repository.dart` | `recordScheduled`, `_updateEvent` and lifecycle wrappers | `smart_reminder_events` | Repository | Unclear; migration adds sync columns but registry has no matching mapping | No | E | Decide local analytics versus optional cloud sync and add an explicit mapping only if needed. | Medium |

## Direct Read Boundary Findings

The requested step is write-audit only, so these were not changed. They should
be handled during repository cleanup because the architecture rule says screens
must read and write Drift through repositories.

| File path | Method/function name | Table affected | Current caller layer | Issue | Required change | Risk |
| --- | --- | --- | --- | --- | --- | --- |
| `lib/src/features/reminders/presentation/providers/reminders_providers.dart` | `activeTrackerItemsProvider` | `tracker_items` | Presentation provider | Direct Drift read | Move query behind `TrackerRepository`. | Medium |
| `lib/src/features/reminders/presentation/providers/reminders_providers.dart` | `activeDuaEntriesProvider` | `dua_entries` | Presentation provider | Direct Drift read | Move query behind `DuaRepository`. | Low |
| `lib/src/features/reminders/presentation/providers/reminders_providers.dart` | `reminderStartupProvider` | `reminder_rules` indirectly via passed `AppDatabase` | Presentation provider | Passes raw database into notification repair service | Replace with a repository-owned maintenance operation. | High |

## Coverage Matrix

| Required wire table | Local storage | Runtime write path found | Current outbox coverage |
| --- | --- | --- | --- |
| `prayer_logs` | `prayer_logs` | Yes | Missing |
| `tracker_categories` | `tracker_categories` | Yes | Missing |
| `tracker_items` | `tracker_items` | Yes | Missing |
| `daily_amal_logs` | `daily_amal_logs` | Yes | Missing |
| `dhikr_items` | `tracker_items` with `section = dhikr` | Yes | Missing |
| `dhikr_logs` | `dhikr_logs` | Yes | Missing |
| `reading_items` | `tracker_items` with `section = reading` | Yes | Missing |
| `reading_logs` | `reading_logs` | Yes | Missing |
| `reflection_logs` | `gunah_logs` | Yes | Missing |
| `kaza_trackers` | `kaza_trackers` | Yes | Missing |
| `kaza_logs` | `kaza_logs` | Yes | Missing |
| `reminder_categories` | `reminder_categories` | Yes | Missing |
| `reminder_rules` | `reminder_rules` | Yes | Missing |
| `dua_user_states` | `dua_user_states` | Yes | Missing |
| `app_settings` | `app_settings` | Yes | Missing; key policy required |

## Recommended Phase 2 Implementation Order

1. Add a shared repository-level mutation helper that can update a local row
   and call `SyncOutboxWriter` inside the same Drift transaction.
2. Define payload mapping for every required wire table, including logical
   tracker-item partitions and `gunah_logs` to `reflection_logs`.
3. Add an `app_settings` key policy separating roaming user settings from
   device-local operational markers.
4. Wire normal repository-owned mutations first: dua, tracker, prayer, kaza,
   reminder categories, reminder rules, and user-visible settings.
5. Move direct service/controller writes behind repositories.
6. Define explicit bootstrap and repair policies for default seeds, demo seed,
   migration backfill, stats snapshot backfill, and core reminder repair.
7. Add architecture tests that fail when presentation, controllers, or services
   directly mutate required syncable tables.
8. Add transaction tests proving that local mutation rollback also rolls back
   the associated outbox enqueue and vice versa.

## What Was Done In This Step

1. Audited handwritten `lib/` database writes and direct Drift access.
2. Mapped every required syncable table to its current local storage path.
3. Classified current write paths using categories A through E.
4. Confirmed that production feature code does not currently enqueue outbox
   operations.
5. Identified app-setting keys that need a sync-versus-device-local policy.
6. Identified non-runtime bootstrap, migration, repair, and demo-data paths
   requiring conservative handling.
7. Recorded direct presentation-layer Drift reads for later repository cleanup.
8. Created this report only. No implementation files were modified.

## Completed Tasks - Implementation of Phase 2 Write Discipline

### 1. Centralized Sync Constants & Payload Conventions
- **Centralized Registry:** Created `lib/core/sync/domain/sync_table_names.dart` exposing string constants for all 15 required syncable tables:
  - `prayer_logs`
  - `tracker_categories`
  - `tracker_items`
  - `daily_amal_logs`
  - `dhikr_items`
  - `dhikr_logs`
  - `reading_items`
  - `reading_logs`
  - `reflection_logs`
  - `kaza_trackers`
  - `kaza_logs`
  - `reminder_categories`
  - `reminder_rules`
  - `dua_user_states`
  - `app_settings`
- **Utility Methods:** Added `SyncTableNames.all` Set and `SyncTableNames.isAllowed(String tableName)` to validate table name syncability.
- **Verification Tests:** Added comprehensive tests inside `test/core/sync/sync_foundation_test.dart` checking that all constants are present, validation behaves correctly, and invalid writes properly throw `ArgumentError`. All tests passed successfully.

### 2. Strengthened SyncOutboxWriter for Consistent Repository Enqueuing
- **Low-Level Schema Operations:** Added `updateOperationStatus` to `SyncOutboxDao` to handle updating operations with explicit error messaging, logging attempt times, and incrementing `attemptCount` safely.
- **Improved API Signatures:**
  - Standardized `enqueueUpsert` parameter signature with `required Map<String, dynamic> payloadJson` and `required int baseVersion`.
  - Standardized `enqueueDelete` parameter signature with `required int baseVersion` and optional custom `payloadJson` fallback (which saves default identifier meta if left null).
- **Outbox Management Operations:** Added standard transactional state-transition methods to `SyncOutboxWriter`:
  - `markSynced(String operationId)`
  - `markFailed(String operationId, String error)`
  - `markConflict(String operationId, String conflictData)`
- **UUID Hardening:** Integrated UUID regex validation directly into `SyncOutboxDao.insertOperation` and `updateOperationStatus` to enforce that `recordRemoteId` and `operationId` conform to correct format rules.
- **Robust Test Coverage:** Added or updated tests in `test/core/sync/sync_foundation_test.dart` validating:
  - Upsert/delete pending entries creation
  - Multi-level parameter constraints and format exceptions
  - Success transitions to `synced`
  - Failure/conflict metadata capturing and retry attempt increments
  - Perfect transactional isolation and rollback capabilities within Drift transactions
- **Verification status:** Both `flutter test` and `flutter analyze` verified perfectly green with zero warnings.

### 3. Per-Feature Sync Mappers
- **Feature Decoupling:** Added clean, decoupled, and feature-specific sync mappers to map Drift row models into snake_case backend payloads:
  - `PrayerSyncMapper` under `lib/src/features/prayer/data/sync/prayer_sync_mapper.dart`
  - `DailyAmalSyncMapper` under `lib/src/features/tracker/data/sync/daily_amal_sync_mapper.dart`
  - `DhikrSyncMapper` under `lib/src/features/tracker/data/sync/dhikr_sync_mapper.dart`
  - `ReadingSyncMapper` under `lib/src/features/tracker/data/sync/reading_sync_mapper.dart`
  - `ReflectionSyncMapper` under `lib/src/features/tracker/data/sync/reflection_sync_mapper.dart`
  - `KazaSyncMapper` under `lib/src/features/prayer/data/sync/kaza_sync_mapper.dart`
  - `ReminderSyncMapper` under `lib/src/features/reminders/data/sync/reminder_sync_mapper.dart`
  - `SettingsSyncMapper` under `lib/src/features/settings/data/sync/settings_sync_mapper.dart`
  - `TrackerSyncMapper` under `lib/src/features/tracker/data/sync/tracker_sync_mapper.dart`
  - `DuaUserStateSyncMapper` under `lib/src/features/dua/data/sync/dua_user_state_sync_mapper.dart`
- **Standardized Formats:**
  - Standardized datetime serializations as consistently formatted ISO-8601 strings.
  - Enabled snake_case key mappings to accommodate future Supabase column conventions.
  - Preserved enum string state designations (no localized text).
- **Unit Test Coverage:** Created a robust test suite in `test/features/sync/sync_mappers_test.dart` checking format, key, date serialization, versioning, and preservation of standard fields for Prayer, DailyAmal, Dhikr, Reminder, and Settings mappers.
- **Verification status:** All 265 tests passed perfectly with zero analyze issues.

### 4. Repository Sync Transaction Helper
- **Minimal Transaction Wrapper:** Added `lib/src/core/sync/sync_repository_transaction.dart` with `SyncRepositoryTransaction.runSyncWrite`.
- **Atomic Write Contract:** Repository methods can run the local Drift mutation and matching `SyncOutboxWriter` enqueue inside the same `AppDatabase.transaction`.
- **Kept Intentionally Small:** The helper does not hide feature-specific mapper logic, does not trigger network sync, and has no Supabase dependency.
- **Atomicity Test Coverage:** Added `test/core/sync/sync_repository_transaction_test.dart` proving:
  - A successful local mutation and outbox enqueue commit together.
  - A forced `SyncOutboxWriter` failure rolls back the local mutation and leaves no outbox row.
  - A failure after a valid outbox enqueue rolls back both the local row and the outbox row.
- **Scope Boundary:** Feature repositories have not been refactored to use the helper yet. That remains a later Phase 2 write-path migration step.
- **Verification status:** `flutter test` passed all 268 tests and `flutter analyze` completed with zero issues.

### 5. Atomicity & Outbox Enqueuing for App Settings Writes
- **Generic Settings Repository:** Designed and built `lib/src/features/settings/data/settings_repository.dart` exposing generic, transaction-safe `getSettingValue`, `setSettingValue`, and `clearSettingValue` methods.
- **Atomic Operations:** Each setting mutation (including theme, locale, time picker style) is executed inside a single Drift transaction:
  - Updates/inserts the local `app_settings` row.
  - Generates the payload JSON using `SettingsSyncMapper`.
  - Atomically enqueues a `SyncOutboxWriter.enqueueUpsert` operation.
- **Metadata Management:** Correctly tracks:
  - version (`previousVersion + 1`)
  - baseVersion (previous row version, or `0` if missing initial row)
  - syncStatus = `pending`
  - sourceDeviceId = current stable `deviceId`
  - updatedAt = `now`
- **Feature Repositories Refactoring:**
  - `ThemeSettingsRepository` inside `theme_controller.dart` refactored to delegate reads and writes through the unified `SettingsRepository`.
  - `LocaleSettingsRepository` inside `locale_controller.dart` refactored to delegate reads, writes, and clears.
  - `TimePickerStyleSettingsRepository` inside `time_picker_style_controller.dart` refactored to delegate reads and writes.
- **Rollback Guarantee:** Completely rolls back the settings update if the outbox enqueue throws an error, tested thoroughly.
- **Testing & Verification:** Added `test/features/settings/settings_sync_test.dart` and updated widget/unit tests across the codebase (`time_picker_style_controller_test.dart`, `time_picker_style_settings_card_test.dart`, `app_time_picker_test.dart`) to construct repositories using the new dependency structure.
- **Verification status:** Ran `flutter analyze` and `flutter test` - all 270 tests compiled and passed perfectly with zero analyze warnings or errors.

### 6. Atomic Tracker Category Writes
- **Repository Dependencies:** Wired `TrackerRepository` with `SyncOutboxWriter`, `SyncDeviceIdService`, and `SyncRepositoryTransaction`.
- **Category Upserts:** Refactored category creation and updates to mutate local Drift rows and enqueue mapped `tracker_categories` upserts atomically.
- **Version Discipline:** Category writes now capture `baseVersion`, increment local `version`, set `syncStatus = pending`, update `updatedAt`, and set `sourceDeviceId`.
- **Conservative Category Removal:** Preserved the existing category archive cascade. Archiving a category soft-deletes each live child `tracker_items` row and the category row, then enqueues one delete operation per affected row in the same transaction.
- **Active Query Discipline:** Category list queries now explicitly exclude rows where `deletedAt != null`.
- **Rollback Coverage:** Added a forced outbox failure test proving category creation rolls back without leaving a local category or partial outbox operation.
- **Test Construction:** Added `test/helpers/tracker_repository_test_factory.dart` so tracker-related tests use an in-memory device-id store and real outbox writer consistently.
- **Scope Boundary:** Normal tracker item create/update/archive/routine-slot writes and reminder-flag routing remain for the next focused slice.
- **Verification status:** `flutter test test/features/tracker`, `flutter test test/core/sync`, and `flutter analyze` passed.

### 7. Atomic Tracker Item Writes
- **Item Upserts:** Refactored tracker item creation and details updates to mutate local Drift rows and enqueue mapped `tracker_items` upserts atomically.
- **Explicit Reorder Surface:** Added `updateTrackerItemSortOrder` so reorder writes remain repository-owned and enqueue an upsert with the previous row version as `baseVersion`.
- **Routine Slot Consolidation:** Routed both existing routine-slot update methods through the same atomic tracker item upsert path.
- **Item Soft Delete:** Refactored item archive into a soft delete that sets `deletedAt`, marks the row pending, increments `version`, sets `sourceDeviceId`, and enqueues `SyncOutboxWriter.enqueueDelete`.
- **Active Query Discipline:** Tracker item list queries now explicitly exclude rows where `deletedAt != null`.
- **Rollback Coverage:** Added a forced outbox failure test proving item creation rolls back without leaving a local item or partial outbox operation.
- **Version Coverage:** Added tests proving create uses `baseVersion = 0`, update uses the previous row version, and reorder increments the row version again.
- **Scope Boundary:** Reminder saves still route their tracker-item reminder flag through a direct helper. That external runtime write path remains for the next focused slice.
- **Verification status:** `flutter test test/features/tracker`, `flutter test test/core/sync`, and `flutter analyze` passed.

### 8. Tracker Item Reminder Flags & Active Read Cleanup
- **Closed Runtime Bypass:** Refactored `ReminderRepository` so tracker-item reminder flags delegate to `TrackerRepository.updateTrackerItemReminderEnabled` instead of mutating `tracker_items` directly.
- **Atomic Reminder Flags:** Enabling or disabling a tracker-item reminder now increments the item version, marks it pending, sets `sourceDeviceId`, and enqueues a mapped `tracker_items` upsert inside the repository sync transaction.
- **Repository-Backed UI Read:** Replaced the reminder presentation provider's direct active tracker-item Drift read with `TrackerRepository.watchAllActiveTrackerItems`.
- **Deleted Row Filtering:** Added explicit `deletedAt IS NULL` guards to active tracker-item reads used by reminder UI, smart reminder counts, and progress-report active item queries.
- **Integration Coverage:** Extended reminder repository tests to verify that enabling a tracker reminder increments the item version and creates the expected `tracker_items` outbox upsert.
- **Conservative Non-Runtime Boundary:** Left the existing tracker category seed and April 2026 demo seed writes unchanged. They are bootstrap/demo paths, not user-owned runtime mutations, and remain documented for later explicit seed policy handling.
- **Verification status:** `flutter test test/features/tracker`, `flutter test test/core/sync`, `flutter test test/features/reminders test/features/progress_reports`, `flutter analyze`, and full `flutter test` passed. Full suite total: 279 tests.

### 9. Atomic Prayer Log Bootstrap & Explicit Status Writes
- **Repository Dependencies:** Wired `PrayerRepository` with `SyncOutboxWriter`, `SyncDeviceIdService`, and `SyncRepositoryTransaction`.
- **Prayer Bootstrap:** Refactored runtime prayer-log creation and Jumuah-mode conversion so each changed `prayer_logs` row is persisted with pending sync metadata and a mapped outbox upsert inside the same Drift transaction.
- **Explicit Prayer Updates:** Refactored fard, Jumuah, Sunnah-before, Sunnah-after, Witr, and note updates through a shared prayer-log mutation path.
- **Version Discipline:** Each explicit mutation re-reads the current row inside the transaction, captures `baseVersion`, increments `version`, updates `updatedAt`, sets `sourceDeviceId`, and enqueues `SyncOutboxWriter.enqueueUpsert`.
- **Prayer Payload Contract:** Updated `PrayerSyncMapper` wire fields from local-storage names to backend contract names: `local_date` and `prayer_key`.
- **Rollback Coverage:** Added a forced outbox failure test proving a fard status update rolls back without changing the local row or leaving an outbox operation.
- **Test Construction:** Added `test/helpers/prayer_repository_test_factory.dart` for real in-memory outbox wiring and an in-memory device-id store.
- **Scope Boundary:** Automatic elapsed-prayer missed marking still uses its previous batch update path. It remains for the next focused slice.
- **Verification status:** `flutter test test/features/prayer`, `flutter test test/core/sync`, `flutter test test/features/sync/sync_mappers_test.dart`, and `flutter analyze` passed.

### 10. Atomic Automatic Prayer Missed Updates
- **Closed Automatic Write Bypass:** Refactored elapsed-prayer missed marking so automatic fard, Jumuah, Sunnah, and Witr status changes use the same repository sync transaction discipline as explicit prayer updates.
- **Automatic Version Discipline:** Each changed `prayer_logs` row is re-read inside the transaction, stamped with pending sync metadata, incremented from its previous version, and paired with a `PrayerSyncMapper` outbox upsert using the captured previous version as `baseVersion`.
- **Atomic Multi-Row Behavior:** Automatic updates for multiple elapsed prayers run in one Drift transaction. If any outbox enqueue throws, all prayer-log changes and any earlier outbox inserts from that transaction roll back.
- **Idempotency:** Re-running elapsed-prayer marking after statuses are updated does not enqueue duplicate upserts.
- **Architecture Guard:** Added a source scan test that rejects `prayer_logs` mutations outside approved data boundaries. The repository is the runtime owner; the existing April 2026 demo seed remains an explicit non-runtime exception.
- **Provider Integration Test Wiring:** Updated the home prayer summary provider test to inject the in-memory prayer repository factory now that prayer writes require outbox and device-id dependencies.
- **Verification status:** `flutter test test/features/prayer`, `flutter test test/architecture`, `flutter test test/core/sync`, `flutter analyze`, and full `flutter test` passed. Full suite total: 286 tests.

### 11. Atomic Daily Amal Log Writes
- **Repository-Owned Runtime Writes:** Refactored `setDailyAmalCompletion` and `setDailyAmalProgress` so lazy creates, done/undone changes, and partial progress updates mutate `daily_amal_logs` through `TrackerRepository`.
- **Atomic Outbox Discipline:** Each runtime write now reads the current row inside `SyncRepositoryTransaction`, writes pending sync metadata, increments updates from the previous row version, stamps `sourceDeviceId`, and enqueues `SyncOutboxWriter.enqueueUpsert` with `SyncTableNames.dailyAmalLogs`.
- **Lazy Create Identity:** New daily-amal rows are re-read after insertion so the locally generated stable `remoteId` is present before `DailyAmalSyncMapper` creates the outbox payload.
- **Payload Contract:** Daily-amal payloads now use `local_date` and include the tracker-item local identity plus resolved tracker-item remote reference.
- **Completion Events:** Preserved existing smart completion-event behavior after the atomic row/outbox commit.
- **Local-Only Repair Boundary:** Left `StatsSnapshotBackfillService` unchanged because it repairs derived snapshot/cache columns that are intentionally absent from the sync payload. The April 2026 demo seed remains an explicit non-runtime fixture boundary.
- **Architecture Guard:** Added a source scan test that rejects `daily_amal_logs` mutations outside the approved repository, schema migration, local-only snapshot repair, and demo-fixture boundaries.
- **Verification status:** `flutter test test/features/tracker test/features/sync/sync_mappers_test.dart`, `flutter test test/core/sync`, `flutter test test/architecture`, `flutter analyze`, and full `flutter test` passed. Full suite total: 289 tests.

### 12. Atomic Dhikr Sync Writes
- **Repository-Owned Runtime Writes:** Refactored `addDhikrCount` and `setDhikrCount` so all dhikr count increments, decrements, and resets mutate `dhikr_logs` through `TrackerRepository`.
- **Dhikr Items Section Isolation:** Enforced section-aware outbox routing. When a tracker item belongs to the `'dhikr'` section, its creation, updates, and soft deletes use `SyncTableNames.dhikrItems` and `DhikrSyncMapper` instead of general `tracker_items`.
- **Atomic Outbox Discipline:** Each mutation is wrapped inside a single Drift transaction that updates the local row and enqueues a mapped outbox operation:
  - Enqueues `SyncOutboxWriter.enqueueUpsert` for create/update/reorder with the previous version as `baseVersion`.
  - Enqueues `SyncOutboxWriter.enqueueDelete` for soft delete/archive of dhikr items.
  - Newly created `dhikr_logs` are generated with a client-side UUID as `remoteId` which is correctly serialized in both the local row and the outbox payload.
- **Dhikr Mapper Integration:** Extended `DhikrSyncMapper` to map both `DhikrLog` rows and logical `TrackerItem` rows cleanly into snake_case payloads.
- **Rollback Coverage:** Added transaction rollback testing verifying that any outbox failure rolls back the local dhikr log and item updates completely.
- **Verification status:** Created `test/features/tracker/dhikr_sync_test.dart` containing 5 comprehensive tests, and verified that all 294 tests across the codebase compile and pass perfectly with zero static analysis issues.

### 13. Atomic Reading Item And Reading Log Writes
- **Reading Items Section Isolation:** Enforced logical `reading_items` outbox routing for `tracker_items` rows with `section = reading`. Create, update, reorder, and soft delete now enqueue with `SyncTableNames.readingItems`.
- **Reading Mapper Integration:** Extended `ReadingSyncMapper` so it maps both `ReadingLog` rows and logical reading `TrackerItem` rows into the sync payload. Reading item upsert/delete payloads no longer fall back to the generic tracker mapper.
- **Reading Log Atomic Writes:** Refactored `setReadingProgress` so lazy create, progress updates, and completion updates run inside `SyncRepositoryTransaction`.
- **Version Discipline:** Reading log writes now capture the previous row version, increment `version`, set `syncStatus = pending`, stamp `updatedAt`, set `sourceDeviceId`, and enqueue `SyncOutboxWriter.enqueueUpsert` with `SyncTableNames.readingLogs`.
- **Stable Remote Identity:** New reading logs are created with a client-side UUID `remoteId`, re-read after insertion, and enqueued with that same stable remote ID.
- **Active Read Cleanup:** `watchReadingLogsForDate` now excludes soft-deleted rows with `deletedAt IS NULL`.
- **Rollback Coverage:** Added `test/features/reading/reading_sync_test.dart` covering reading item create/update/reorder/delete outbox routing, reading progress/completion outbox upserts, stable reading log `remoteId`, and rollback when outbox enqueue fails.
- **Architecture Guard:** Added a source scan test that rejects `reading_logs` mutations outside approved data, migration, demo-fixture, and local-only snapshot repair boundaries.
- **Verification status:** `flutter test test/features/reading`, `flutter test test/features/tracker`, `flutter test test/core/sync`, `flutter test test/architecture`, and `flutter analyze` passed.

### 14. Atomic Reflection Log Writes
- **Repository-Owned Runtime Writes:** Refactored `setGunahReflection` so reflection/gunah log creates and updates mutate local `gunah_logs` only through `TrackerRepository`.
- **Reflection Wire Table:** Reflection log outbox operations now use `ReflectionSyncMapper` with `SyncTableNames.reflectionLogs`, preserving the local `gunah_logs` storage and wire-table `reflection_logs` contract.
- **Atomic Outbox Discipline:** Reflection create/update writes now run inside `SyncRepositoryTransaction`, update the local row, stamp sync metadata, and enqueue an outbox upsert in one Drift transaction.
- **Soft Delete Surface:** Added `deleteGunahReflection` to soft-delete a reflection log, set `deletedAt`, mark `syncStatus = pending`, increment `version`, set `sourceDeviceId`, and enqueue a delete outbox operation with the previous row version as `baseVersion`.
- **Version Discipline:** Reflection log updates capture the previous row version, increment `version`, set `updatedAt`, and set `sourceDeviceId`. New logs use a client-generated stable `remoteId`.
- **Active Read Cleanup:** `watchGunahLogsForDate` now excludes rows where `deletedAt IS NOT NULL`.
- **Privacy Guard:** Added reflection-focused tests that use redacted placeholder note text and scan source logging calls to prevent debug output of reflection note/payload content.
- **Architecture Guard:** Added a source scan test that rejects `gunah_logs` runtime mutations outside approved repository, migration, demo-fixture, and local-only snapshot repair boundaries.
- **Verification status:** `flutter test test/features/reflection`, `flutter test test/features/tracker`, `flutter test test/core/sync`, `flutter test test/architecture`, and `flutter analyze` passed.

### 15. Atomic Kaza Tracker And Kaza Log Writes
- **Repository Dependencies:** Wired `KazaRepository` with `SyncOutboxWriter`, `SyncDeviceIdService`, and `SyncRepositoryTransaction`.
- **Kaza Tracker Upserts:** Refactored `ensureKazaTrackersExist`, `setPendingCount`, and `setDailyTarget` so tracker creates and updates stamp sync metadata and enqueue `SyncTableNames.kazaTrackers` upserts through `KazaSyncMapper`.
- **Kaza Log Upserts:** Refactored `incrementKaza` and `decrementKaza` so kaza log creates and count updates stamp sync metadata and enqueue `SyncTableNames.kazaLogs` upserts through `KazaSyncMapper`.
- **Multi-Row Atomicity:** Kaza completion and undo actions now update both `kaza_logs` and `kaza_trackers` plus both outbox operations inside one Drift transaction when both rows change.
- **Soft Delete Surface:** Added `deleteKazaTracker` and `deleteKazaLog` to set `deletedAt`, mark rows pending, increment `version`, set `sourceDeviceId`, and enqueue delete outbox operations.
- **Active Read Cleanup:** Kaza tracker and date-log streams now exclude rows where `deletedAt IS NOT NULL`.
- **Rollback Coverage:** Added `test/features/kaza/kaza_sync_test.dart` covering tracker upsert enqueue, completion log plus tracker upserts, soft delete outbox operations, required identity/sync payload fields, and rollback when the second outbox enqueue fails.
- **Architecture Guard:** Added a source scan test that rejects `kaza_trackers` and `kaza_logs` runtime mutations outside approved repository, migration, and demo-fixture boundaries.
- **Verification status:** `flutter test test/features/kaza`, `flutter test test/features/prayer/kaza_repository_test.dart`, `flutter test test/core/sync`, `flutter test test/architecture`, and `flutter analyze` passed.

### 16. Atomic Reminder Rule And Category Writes
- **Repository Dependencies:** Wired `ReminderRepository` and `ReminderCategoryRepository` with `SyncOutboxWriter`, `SyncDeviceIdService`, and `SyncRepositoryTransaction`.
- **Reminder Rule Upserts:** Refactored fixed-time and prayer-relative reminder saves so creates and updates stamp sync metadata, increment versions from the captured `baseVersion`, and enqueue `SyncTableNames.reminderRules` upserts through `ReminderSyncMapper`.
- **Reminder Rule Deletes:** Refactored disable and duplicate-repair paths to soft-delete reminder rules, mark them pending, increment versions, set `sourceDeviceId`, and enqueue `reminder_rules` delete operations in the same Drift transaction.
- **Reminder Category Writes:** Refactored category create, update, default bootstrap, and soft delete paths through `ReminderCategoryRepository` with mapped `SyncTableNames.reminderCategories` upsert/delete outbox operations.
- **Closed Service Bypasses:** Removed smart reminder preset follow-up Drift writes by passing `deliveryMode`, `titleKey`, and `descriptionKey` into repository saves. Moved core reminder repair from `ReminderNotificationService` into `ReminderRepository.ensureCoreReminderRules`.
- **Scheduling Boundary:** Kept Android/local notification scheduling outside repository transactions. Repository save failures prevent the follow-up scheduling callback, while scheduling failures do not roll back the persisted row/outbox mutation.
- **Rollback Coverage:** Extended reminder repository tests to cover rule upsert/delete outbox operations, category upsert/delete outbox operations, rollback on forced outbox failure, and no scheduling callback after a failed repository transaction.
- **Architecture Guard:** Added a source scan test that rejects `reminder_rules` and `reminder_categories` runtime mutations outside approved repository, migration, and core seed boundaries.
- **Verification status:** `flutter test test/features/reminders`, `flutter test test/core/sync`, `flutter test test/architecture`, and `flutter analyze` passed.

### 17. Atomic Dua User State Writes
- **Scope Confirmation:** `dua_user_states` exists and is registered as a syncable table. The current schema supports favorite state and personal notes; it does not currently have read/completed columns or repository methods.
- **Repository Dependencies:** Wired `DuaRepository` with `SyncOutboxWriter`, `SyncDeviceIdService`, and `SyncRepositoryTransaction`.
- **Dua State Upserts:** Refactored favorite/unfavorite and personal-note writes so they stamp sync metadata, increment versions from the captured `baseVersion`, clear any prior tombstone on reactivation, and enqueue `SyncTableNames.duaUserStates` upserts through `DuaUserStateSyncMapper`.
- **Reset Semantics:** Added `resetUserState` as the explicit reset/delete surface. It soft-deletes the per-user state row and enqueues a `dua_user_states` delete operation in the same Drift transaction.
- **Read Discipline:** Active dua user state streams now exclude soft-deleted rows. Global dua categories and entries remain local bundled content and are not synced as per-user data.
- **Rollback Coverage:** Extended `test/features/dua/dua_repository_test.dart` to cover favorite/unfavorite upserts, personal-note upsert payloads, soft-delete reset outbox behavior, and rollback when outbox enqueue fails.
- **Architecture Guard:** Added a source scan test that rejects `dua_user_states` runtime mutations outside `DuaRepository` and schema/migration code.
- **Verification status:** `flutter test test/features/dua`, `flutter test test/core/sync`, `flutter test test/architecture`, and `flutter analyze` passed.

### 18. Architecture Enforcement For Repository Write Discipline
- **Sync Table Contract Guard:** Added an architecture test asserting `SyncTableNames` still contains every required Phase 2 syncable table: prayer, tracker, daily amal, dhikr, reading, reflection, kaza, reminder, dua user state, and app settings tables.
- **Layer Write Guard:** Added a broad source scan that blocks presentation, application, screen/widget sublayers, and controller/notifier files outside data/repository boundaries from depending on generated syncable Drift write classes or directly mutating syncable tables.
- **Forbidden Patterns Covered:** The new guard catches syncable table companions/classes, direct `into`, `update`, `delete`, `replace`, raw SQL mutation, direct mutation transactions, custom mutation APIs, and DAO dependencies in restricted layers.
- **No Allowlist Added:** A current application-layer `app_settings` bypass in `StrongAlarmReliabilityPreferencesController` was routed through `SettingsRepository` instead of allowlisting the violation.
- **Existing Guards Preserved:** Kept all table-specific mutation boundary tests in place and did not weaken their repository/migration/demo-fixture allowlists.
- **Verification status:** `flutter test test/architecture` and `flutter analyze` passed.

### 19. Focused Syncable Repository Atomicity Tests
- **Dedicated Atomicity Suite:** Added `test/core/sync/syncable_repository_atomicity_test.dart` as a focused cross-repository rollback suite for syncable writes.
- **Settings Rollback:** Added coverage proving an existing `app_settings` row remains unchanged and no outbox row is inserted when `SettingsRepository.setSettingValue` fails during `enqueueUpsert`.
- **Prayer Rollback:** Added coverage proving `PrayerRepository.updateFardStatus` rolls back an existing `prayer_logs` row when the outbox enqueue throws.
- **Daily Amal Rollback:** Added coverage proving `TrackerRepository.setDailyAmalCompletion` does not leave a new `daily_amal_logs` row or outbox entry when enqueue fails.
- **Reminder Rollback And Scheduling Boundary:** Added coverage proving an existing `reminder_rules` update rolls back on enqueue failure and a follow-up scheduling callback is not run.
- **Kaza Multi-Row Rollback:** Added coverage proving a kaza completion that inserts a `kaza_logs` row and updates a `kaza_trackers` row rolls back both local changes and the earlier outbox insert when the second enqueue fails.
- **Verification status:** `flutter test test/core/sync`, `flutter test test/features`, and `flutter analyze` passed.

### 20. Comprehensive Sync Mapper Payload Contract Tests
- **Expanded Mapper Coverage:** Reworked `test/features/sync/sync_mappers_test.dart` into a contract suite covering `PrayerSyncMapper`, `DailyAmalSyncMapper`, `DhikrSyncMapper`, `ReadingSyncMapper`, `ReflectionSyncMapper`, `KazaSyncMapper`, `ReminderSyncMapper`, `SettingsSyncMapper`, `TrackerSyncMapper`, and `DuaUserStateSyncMapper`.
- **Common Sync Fields:** Added shared assertions that mapper payloads include stable `remote_id`, optional `user_id`, ISO-8601 `created_at`, `updated_at`, and nullable `deleted_at`, plus `version` and optional `source_device_id`.
- **Backend-Ready Domain Fields:** Added table-specific field assertions for prayer status, tracker category/item metadata, daily amal progress, dhikr counts, reading progress, reflection status, kaza tracker/log counts, reminder rule/category scheduling fields, settings keys, and per-user dua state.
- **No Local-Only Payload Leakage:** Added checks that mapper payloads omit local-only sync plumbing such as local `id`, `sync_status`, and `last_synced_at`, and that tracker-log mappers omit computed snapshot/cache fields.
- **Stable Internal Values:** Added checks that enum/status payload values use internal stored values like `fajr`, `prayed`, `on_time`, `reading_progress`, and `before_prayer_start`, not localized display labels.
- **Reflection Privacy Guard:** Used placeholder private note text only, avoided printing/logging reflection payloads, and added a source scan proving `ReflectionSyncMapper` has no `print`, `debugPrint`, `log`, or `payloadJson` diagnostics.
- **Verification status:** `flutter test test/features/sync/sync_mappers_test.dart`, `flutter test test/core/sync`, `flutter test test/features`, and `flutter analyze` passed.

### 21. Final App Settings Write Boundary Closeout
- **Syncable Settings Policy:** Classified user-facing `app_settings` keys as syncable/restorable and routed them through `SettingsRepository`:
  - `onboarding.completed`
  - `onboarding.setup_mode`
  - `prayer.jumuah_tracking_enabled`
  - `prayer.time.latitude`
  - `prayer.time.longitude`
  - `prayer.time.location_label`
  - `prayer.time.calculation_method`
  - `prayer.time.madhab`
  - `prayer.time.high_latitude_rule`
  - `prayer.jamaah.time.<prayer>`
  - `prayer.jamaah.override.date`
  - `prayer.jamaah.override.time.<prayer>`
- **Local-Only Settings Policy:** Moved device/internal scheduling and migration flags out of `app_settings` and into `sync_metadata`:
  - `prayer.notify.last_window_day`
  - `reminder_beep_channel_migration_v5_done`
  - `reminder_default_sound_channel_migration_v6_done`
  - `smart_suggestion.state.<id>`
  - `smart_suggestion.later.<id>`
- **SettingsRepository Batch API:** Added atomic batch methods for setting and clearing multiple settings:
  - `setSettingValuesAtomic`
  - `clearSettingValuesAtomic`
  - `updateSettingValuesAtomic`
- **Atomic Batch Discipline:** Each changed syncable setting now updates `syncStatus`, `updatedAt`, `version`, and `sourceDeviceId`, captures the previous row version as `baseVersion`, maps payloads with `SettingsSyncMapper`, and enqueues `app_settings` outbox operations in the same Drift transaction.
- **Soft Delete Discipline:** Clearing a syncable setting now soft-deletes the row and enqueues `SyncOutboxWriter.enqueueDelete` instead of physically deleting or emitting an ambiguous upsert.
- **Repository Refactors:** Routed onboarding, prayer time, Jumuah tracking, and Jama'ah setting writes through `SettingsRepository`. Prayer notification window markers, reminder notification channel migration flags, and smart reminder suggestion state now use `SyncMetadataDao`.
- **Architecture Guard:** Added an all-`lib/` architecture test that rejects direct `appSettings` mutations outside `SettingsRepository` and schema/migration code.
- **Test Coverage:** Added coverage for onboarding outbox writes, prayer-time batch outbox writes, Jama'ah outbox writes, Jama'ah soft-delete clearing, local-only reminder migration metadata, and settings batch rollback when a later outbox enqueue throws.
- **Verification status:** `flutter analyze`, `flutter test test/features/settings`, `flutter test test/features/prayer`, `flutter test test/features/reminders`, `flutter test test/architecture`, full `flutter test`, and `git diff --check` passed.
