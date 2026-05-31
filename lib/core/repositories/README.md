# Repository and Provider Architecture

This directory establishes the architectural rules and conventions for the application's repository and state management layers, guaranteeing clean separation of concerns and an offline-first data model.

## Core Architecture Rules

1. **Direct DAO Access Forbidden in UI**: UI screens must not talk to Drift DAOs directly.
2. **Direct Backend Access Forbidden in UI**: UI screens must not talk to Supabase or any backend APIs directly.
3. **UI Communicates via Riverpod**: UI screens talk exclusively to Riverpod notifiers, controllers, or providers.
4. **Controllers Call Repositories**: Riverpod controllers coordinate user interactions by calling methods on repositories.
5. **Repositories are the Write Boundary**: Repositories act as the single write boundary for application state. They are responsible for business validation, database mutation, and coordination.
6. **Repositories Coordinate DAOs**: Repositories may call DAOs or tables to read and write database records.
7. **Atomic Local-and-Sync Mutations**: Syncable repositories must eventually write local changes and enqueue sync operations in the same Drift transaction to avoid out-of-sync states.
8. **DAOs are Storage-Level Only**: DAOs should remain focused on storage-level operations only and must not contain high-level sync or business logic orchestration.
9. **Backend Clients are Hidden**: Backend clients (such as Supabase clients) must be completely hidden behind sync or auth repositories.
10. **Backend Read Violation**: A direct backend read in a screen is a severe architecture violation unless explicitly documented for auth-only flows (e.g., initial user signup or password reset flows).

---

## Example Flows

### Accepted Flow (Offline-First Sync Pattern)

```
PrayerScreen
  └──> PrayerController (Riverpod Notifier)
        └──> PrayerRepository (Write Boundary)
              └──> PrayerDao / Drift Tables (Storage)
              └──> SyncOutboxWriter (Drift Transaction)
```

### Forbidden Flow (Direct-to-Cloud Pattern)

```
[VIOLATION] PrayerScreen
              └──> Supabase client
                    └──> Remote prayer_logs table
```
