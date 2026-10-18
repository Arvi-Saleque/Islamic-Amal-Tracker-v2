# Backend Phase 0 Implementation Notes

In this phase, we explicitly **froze the offline-first sync architecture decision** and **established the folder structure scaffolding** for the future offline-first sync, auth, and restore modules without modifying any application behavior or introducing new dependencies.

### What has been done:
1. Created the Architecture Decision Record (ADR) file at `docs/architecture/adr/0001-offline-first-sync-architecture.md`.
2. Formalized the permanent sync architecture including:
   - Drift / SQLite for local, Supabase for cloud
   - Offline-first, local-first style
   - Outbox + incremental pull for synchronization
   - Soft deletes and version-based conflict resolution
3. Documented mandatory architectural constraints to guarantee UI responsiveness, explicitly forbidding direct UI-to-Cloud communication for application state.
4. Documented clear data flows with diagrams for both accepted and forbidden patterns.
5. Added the dependency-free code representation of the Phase 0 architecture decision at `lib/core/sync/sync_architecture.dart`.
6. Added immutable enums/constants for the selected local database, cloud database, auth provider, sync style, sync method, delete method, cloud identity strategy, conflict strategy, restore strategy, and backend-read rule.
7. Created the full module and clean architecture folder scaffolding with dedicated `README.md` files defining architectural rules and responsibilities:
   - **Sync Module (`lib/core/sync/`)**:
     - `lib/core/sync/`: Owns contracts and orchestration (Drift/outbox to backend and back). No direct UI usage.
     - `lib/core/sync/domain/`: Pure sync models/interfaces. No Flutter or Supabase imports.
     - `lib/core/sync/data/`: Drift-backed outbox and metadata persistence.
     - `lib/core/sync/application/`: SyncEngine orchestration and retry policies.
     - `lib/core/sync/infrastructure/`: Supabase client and backend integrations.
     - `lib/core/sync/debug/`: Diagnostic controller helpers (avoids logging sensitive payloads).
   - **Auth Module (`lib/core/auth/`)**:
     - `lib/core/auth/`: Auth abstraction boundary. Supabase Auth will be hidden behind `AuthRepository`.
     - `lib/core/auth/domain/`: Pure domain contracts and entities.
     - `lib/core/auth/data/`: Session tokens and storage persistence.
     - `lib/core/auth/application/`: Session state coordination and cross-module notifications.
   - **Restore Module (`lib/core/restore/`)**:
     - `lib/core/restore/`: Bootstrap restore contracts and orchestration for loading cloud backups into Drift.
     - `lib/core/restore/domain/`: Pure restore domain interfaces.
     - `lib/core/restore/application/`: Backup archive feeding and local database seeding workflows.
     - `lib/core/restore/infrastructure/`: Remote storage backup client endpoints.
8. Added Phase 0 core sync domain types under `lib/core/sync/domain/`:
   - `sync_enums.dart`: Stable wire-name enums for sync operation types, operation statuses, record statuses, directions, and syncable table identifiers.
   - `sync_ids.dart`: Immutable string value objects for remote IDs, operation IDs, device IDs, user IDs, and cursors with non-empty validation and safe string previews.
   - `sync_contracts.dart`: Abstract sync mapper, remote applier, and UTC clock interfaces only.
9. Added the Phase 0 syncable table registry at `lib/core/sync/domain/syncable_table_registry.dart`, separating required backend MVP tables from optional later tables and marking sensitive-content and post-restore rebuild requirements.
10. Added registry tests covering required MVP table coverage, duplicate wire-name protection, sensitive table flags, and reminder post-restore rebuild flags.
11. Added Phase 0 backend boundary contracts without Supabase wiring:
   - `lib/core/sync/domain/sync_requests.dart`: Immutable push, pull, bootstrap restore request models plus sync operation envelopes.
   - `lib/core/sync/domain/sync_responses.dart`: Immutable push, pull, bootstrap restore response models plus remote change, conflict, and rejection envelopes.
   - `lib/core/sync/infrastructure/sync_backend_client.dart`: Abstract backend client interface for future push, pull, and bootstrap restore implementations.
12. Added the Phase 0 app-level Auth boundary without Supabase wiring:
   - `lib/core/auth/domain/auth_user.dart`: Immutable `AppAuthUser` model.
   - `lib/core/auth/domain/auth_state.dart`: Sealed auth state model for unknown, signed out, signed in, loading, and error states.
   - `lib/core/auth/domain/auth_repository.dart`: Abstract `AuthRepository` interface documenting that feature code must use this boundary and must not call Supabase/auth backends directly.
13. Added the Phase 0 bootstrap restore boundary without implementation:
   - `lib/core/restore/domain/bootstrap_restore_service.dart`: Abstract `BootstrapRestoreService` for reinstall/new-device bootstrap restore into local Drift.
   - `lib/core/restore/domain/restore_result.dart`: Immutable restore summary containing success state, server cursor, restored table/record counts, restored table names, warnings, and error message.
14. Added the Phase 0 post-restore rebuild contract at `lib/core/restore/domain/post_restore_rebuilder.dart`, defining a future rebuild handoff for dashboard cache, habit insights, reminder schedules, prayer-relative alarms, Android widgets, and provider/app state reloads after restored rows are written to Drift.
15. Added the Phase 0 soft delete policy contract at `lib/core/sync/domain/soft_delete_policy.dart`, backed by `SyncableTableRegistry`, with required backend MVP tables using `deleted_at`/`deletedAt` soft-delete semantics and optional cache tables not requiring soft delete by default.
16. Added soft delete policy tests covering prayer logs, tracker items, reminder rules, explicit `app_settings` soft-delete behavior, and optional cache table defaults.

17. Added the Phase 0 conflict policy contract at `lib/core/sync/domain/conflict_policy.dart`, defining how version conflicts between local and server payloads are resolved.
   - `DefaultConflictPolicy` implements explicit rules for Phase 0 tables:
     - `app_settings` defaults to `acceptServer` as a placeholder (timestamp merge pending).
     - `tracker_items`, `reflection_logs`, etc., explicitly respect `deleteWins` over an update.
     - `prayer_logs` mandates `manualReview` since true field-level merging is deferred.
     - `dhikr_logs` defaults to `acceptServer` as a placeholder.
     - `reminder_rules` defaults to `acceptServer` as a placeholder.
     - Unknown tables default to `manualReview`.
18. Added soft delete and explicit table resolution tests for `DefaultConflictPolicy` at `test/core/sync/domain/conflict_policy_test.dart`.
19. Created repository boundary architectural rules and flows document at `lib/core/repositories/README.md`, clarifying that repositories act as the write boundary for future sync transactions and forbidding direct UI access to Drift DAOs or remote backend services.
20. Documented the write boundary rule inside the existing `AuthRepository` core interface.
21. Created the formal Phase 0 backend/sync implementation checklist at `docs/backend-sync/phase-0-checklist.md` documenting completed Phase 0 items, explicitly mapping deferred features under the "Do Not Start Yet" section, and defining the formal "Definition of Done" for Phase 0.
22. Added the Phase 0 offline-first architecture guard test at `test/architecture/offline_first_architecture_test.dart`, scanning UI/presentation Dart files for direct Supabase/backend access patterns and failing with file, line, and matched-pattern details.
23. Extended the offline-first architecture guard test to scan UI/presentation Dart files for direct DAO, DAO provider, and raw Drift database access, preserving the intended UI -> Riverpod Notifier/Controller -> Repository -> DAO -> Drift flow.
24. Added the Phase 0 sync architecture smoke test at `test/core/sync/sync_architecture_test.dart`, verifying the permanent architecture constants and backend-read rule in automated checks.

No existing runtime behavior, generated files, dependencies, or feature modules were modified.
