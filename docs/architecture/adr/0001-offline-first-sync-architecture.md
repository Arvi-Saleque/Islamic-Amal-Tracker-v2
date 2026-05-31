# ADR 0001: Offline-First Sync Architecture

## Context
The application needs a reliable synchronization mechanism to ensure user data is backed up and accessible across devices, while maintaining a snappy and robust offline experience. Users expect the app to function fully without an internet connection, and synchronize data seamlessly in the background when connectivity is available.

## Decision
We have decided to adopt a permanent **offline-first, local-first** synchronization architecture with the following core technologies:
- **Local DB:** Drift / SQLite
- **Cloud DB:** Supabase PostgreSQL
- **Auth:** Supabase Auth
- **Sync style:** offline-first, local-first
- **Sync method:** outbox + incremental pull
- **Delete method:** soft delete
- **Cloud identity:** remoteId UUID
- **Conflict strategy:** version-based
- **Restore method:** bootstrap sync

## Mandatory Rules
1. App screens must never read directly from backend APIs.
2. App screens must always read from local Drift through repositories/providers.
3. Backend/Supabase is only used for sync, backup, restore, auth, and future shared features.
4. All user-owned records must eventually have a stable local-generated `remoteId` UUID.
5. Deletes must be soft deletes using `deletedAt`, not physical deletes, for syncable user data.
6. Every syncable write must eventually be atomic: local row mutation + `sync_outbox` operation in the same Drift transaction.
7. Conflict resolution will use version/baseVersion.
8. Reinstall restore must use bootstrap sync to rebuild local Drift from cloud.
9. Android reminders/widgets must be rebuilt from local Drift after restore.
10. Family plan must not be implemented until single-user sync is stable.

## Accepted Data Flow
All user interactions resulting in data changes must flow through the local database first, queuing changes for background sync.

```text
UI
→ Controller / Riverpod Notifier
→ Repository
→ Drift DAO
→ Sync Outbox
→ Sync Engine
→ Supabase
```

## Forbidden Architecture
Any architecture where the UI directly awaits a network response from the cloud database to render state is strictly forbidden.

```text
UI
→ Supabase API
→ Screen state
```

## Restore Flow
Upon app reinstall or explicit restore, the application will perform a **bootstrap sync** to rebuild the local Drift database from the cloud.
- Re-fetch all data belonging to the user via Supabase.
- Populate local Drift database.
- Re-register Android reminders/widgets using the restored local Drift data.

## Conflict Strategy Summary
Conflicts are resolved using a **version-based** approach. Each record holds a `version` or `baseVersion`. During sync, if the cloud version is newer than the local base version, conflict resolution rules (e.g., client wins, server wins, or merge) apply, ensuring eventual consistency.

## Consequences
- The application will remain fully functional offline.
- Significant complexity is shifted to the background Sync Engine (managing the outbox and incremental pull).
- All models and database schemas must be updated to support UUIDs (`remoteId`), `deletedAt`, and `version` fields.
- Ensuring atomic transactions for local mutation and outbox appending will require careful DAO design.

## Non-goals for Phase 0
- Modifying existing application behavior.
- Implementing the actual sync engine or API connections.
- Adding Supabase dependencies.

## Future Phases
- Phase 1: Integrate Supabase Auth and client setup.
- Phase 2: Schema updates (UUIDs, soft deletes, versions).
- Phase 3: Outbox implementation and incremental pull logic.
- Phase 4: Family plan implementation (post-single-user stability).
