# Settings Page Implementation & Sync Architecture Guide

This guide explains how the `settings_screen.dart` was implemented to instantly sync between the local database and the Supabase cloud, serving as a tutorial for implementing similar pages in the future.

## Core Concepts

The application uses an offline-first architecture with **Drift** (SQLite) as the source of truth for UI, and a robust background sync engine that pushes to and pulls from **Supabase**.

1. **Local -> Cloud (Push)**: When you make a change (e.g. creating an Amal, updating a setting), you **ONLY** write to the local Drift database. A trigger/interceptor in the data layer enqueues a "Pending Sync Operation" into the `sync_outbox`. A background sync worker (`SyncEngine`) later pushes this outbox queue to Supabase.
2. **Cloud -> Local (Pull)**: The `SyncEngine` periodically fetches changes from Supabase (using a `last_pulled_cursor` to only fetch new data) and applies them directly to the local Drift database.
3. **Instant UI Updates**: Because the UI uses Riverpod Streams (`watch()` or `StreamProvider`) tied to Drift tables, any changes to the local database—whether made by the user or by a background Pull sync—are instantly reflected on the screen.

---

## How Local -> Cloud Works

When a user modifies a setting (e.g., toggling "Is Default" for a category), the flow is:

1. **User Interaction**: User taps a toggle.
2. **Local Repository**: The UI calls a method on a repository, e.g., `updateTrackerCategory()`.
3. **Drift Update**: The repository updates the Drift database.
   - Importantly, it updates the `sync_status` column to `pending`.
   - It also increments the `version` and updates `updated_at`.
4. **Outbox Enqueue**: The data access object (DAO) intercepts this update and inserts a row into `sync_outbox` containing the JSON payload of the change.
5. **Sync Engine (Push)**: 
   - `SyncEngine.runPushOnce()` picks up the `pending` operation from the outbox.
   - It sends the payload to the Supabase edge function `sync_push`.
   - If accepted, the edge function might resolve conflicts and return an accepted `recordRemoteId`.
   - `Phase6SyncLocalApplier.markSynced()` updates the local row's `sync_status` to `synced` and updates the `remote_id` if it changed.

### What You Need To Do (Implementation)

To ensure this works for a new entity:
- Ensure the table has `sync_status`, `remote_id`, `version`, `updated_at`, etc.
- In your Repository/DAO, always write to the database and use `insertOnConflictUpdate` or `update`.
- Ensure the `TrackerSyncMapper` (or equivalent mapper) properly serializes the entity to JSON.
- DO NOT manually call Supabase from the UI. **Always write to Drift.**

---

## How Cloud -> Local Works

When data is changed on another device or directly in Supabase:

1. **Background Pull**: The `SyncEngine.runPullOnce()` function runs periodically (or via Pull-to-Refresh).
2. **Fetch Changes**: It calls the Supabase edge function `sync_pull`, sending the device's last known cursor.
3. **Apply Remote Changes**: `Phase7SyncRemoteApplier` processes the returned changes.
   - It iterates through the payload and maps it to Drift Companion objects.
   - It updates or inserts records into the local Drift tables with `sync_status = 'synced'`.
4. **Reactive UI**: Because Drift emits a new event on its Stream whenever a table changes, the Riverpod provider providing that stream automatically rebuilds the UI with the new data.

### What You Need To Do (Implementation)

To ensure cloud updates appear immediately:
- In your UI, consume data using a `StreamProvider` or `watch()` on a stream from the Drift repository.
- **Example**: `ref.watch(trackerCategoriesStreamProvider)`.
- Avoid fetching data as one-off `Future`s if you want instant real-time updates.

---

## Pull-to-Refresh Implementation

To force an immediate sync and update the UI instantly when the user pulls down:

1. **Wrap with RefreshIndicator**: Wrap your main list view or scroll view with a `RefreshIndicator`.
2. **Trigger Sync**: In the `onRefresh` callback, manually trigger a push and pull cycle.
3. **Await Completion**: Await the sync futures so the loading spinner stays active until the sync finishes.
4. **Automatic UI Update**: Once the pull completes, `Phase7SyncRemoteApplier` writes to Drift, triggering the Stream, which updates the UI instantly before the spinner disappears!

### Important Code Snippet

```dart
// Inside your build method
return RefreshIndicator(
  onRefresh: () async {
    // 1. Force a manual Push to send any pending local changes
    await ref.read(phase6ManualPushControllerProvider.notifier).forcePush();
    
    // 2. Force a manual Pull to fetch any remote changes
    await ref.read(syncRunPullOnceProvider)();
    
    // The Riverpod Streams connected to Drift will automatically 
    // rebuild the UI with the new data!
  },
  child: ListView( ... ),
);
```

## Troubleshooting Foreign Key Sync Failures

If you encounter `violates foreign key constraint`, it usually means the parent record (e.g., `Category`) wasn't fully synced or its `remote_id` wasn't resolved before the child record (e.g., `Item`) tried to push.

**How we fixed it:**
1. **Dynamic Resolution**: `SyncBatcher` now dynamically resolves foreign keys right before pushing. It checks `category_local_id`, looks up the category in SQLite, and updates the payload's `category_id` to match the *current* `remote_id` of the category.
2. **Conflict Handling**: `Phase6SyncLocalApplier` now correctly updates the local `remote_id` if Supabase resolves a unique constraint conflict and assigns a new `remote_id`.
