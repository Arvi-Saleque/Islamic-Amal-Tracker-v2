# Phase 0 Backend/Sync Implementation Checklist

This checklist tracks the design, boundaries, and validation requirements for Phase 0 (scaffolding and freezing architectural choices) of the offline-first sync engine.

## Phase 0 Architecture Decision & Scaffolding

- [x] ADR created (`docs/architecture/adr/0001-offline-first-sync-architecture.md`)
- [x] Sync architecture constants added (`lib/core/sync/sync_architecture.dart`)
- [x] Sync/auth/restore folders created with dedicated README boundaries
- [x] UI cannot directly read backend constraint formalized
- [x] UI cannot directly write DAOs constraint formalized
- [x] Repository boundary documented (`lib/core/repositories/README.md`)
- [x] Syncable table registry created (`lib/core/sync/domain/syncable_table_registry.dart`)
- [x] Backend boundary interface created (`lib/core/sync/infrastructure/sync_backend_client.dart`)
- [x] Auth boundary interface created (`lib/core/auth/domain/auth_repository.dart`)
- [x] Restore boundary interface created (`lib/core/restore/domain/bootstrap_restore_service.dart`)
- [x] Post-restore rebuild contract created (`lib/core/restore/domain/post_restore_rebuilder.dart`)
- [x] Soft delete policy defined (`lib/core/sync/domain/soft_delete_policy.dart`)
- [x] Version conflict policy defined (`lib/core/sync/domain/conflict_policy.dart`)
- [x] Architecture tests added (Registry, Soft Delete, and Conflict Policy)
- [x] `flutter analyze` passes perfectly with 0 issues
- [x] Architecture tests pass completely

---

## Do Not Start Yet (Deferred to Later Phases)

The following items are explicitly **out of scope** for Phase 0 and must not be started yet:
- Supabase schema creation (database tables, policies, triggers)
- Real SyncEngine implementation (orchestration, background sync workers)
- Real push/pull HTTP/RPC endpoints
- Real bootstrap restore download/unpack integration
- Family plan features
- Dashboard/admin panel interfaces
- Multi-device advanced conflict resolution UI screens

---

## Definition of Done for Phase 0

Phase 0 is done when the codebase has explicit architectural contracts and tests preventing accidental backend-first implementation, while app runtime behavior remains unchanged.
