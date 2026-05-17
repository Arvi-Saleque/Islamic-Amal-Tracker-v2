# Amal Tracker v2 — Backend & Data Architecture

---

## 1. Is all current data 100% persistent?

**Yes, fully.** Every record written to the local database survives app restarts, device restarts, and Android memory pressure kills. Nothing is kept in memory only. The Drift/SQLite database is opened from `getApplicationDocumentsDirectory()`, which Android backs up to the user's Google account via Auto Backup unless explicitly excluded. The app-specific data directory is not cleared unless the user manually clears app data from Android settings or uninstalls.

The only non-persistent data is:
- Scheduled local notification slots (Android system `AlarmManager` alarms). These are lost if the user clears notifications or forces-stops the app. The rolling-window scheduler re-creates them on the next app open.
- In-memory Riverpod provider state (rebuilt fresh each launch from the database).

---

## 2. Local Storage — How and Where

### Storage engine

**Drift (formerly Moor) + SQLite via `sqlite3` native library.**

Drift is a type-safe Dart ORM that generates Dart classes from table definitions. At runtime it calls the underlying SQLite engine through a platform channel. On Android, the native `sqlite3` library is bundled with the app.

### File location

```
Android (internal storage, app-private):
/data/user/0/com.arvisaleque.islamic_amal_tracker_v2/app_flutter/amal_tracker.sqlite
```

This path is resolved at runtime via `path_provider`'s `getApplicationDocumentsDirectory()`. It is sandboxed to the app and cannot be read by other apps without root access.

### File format

A single binary **SQLite 3** database file. Internally it uses B-tree pages (default 4096 bytes per page). All strings are UTF-8. All timestamps are stored as Unix epoch integers in milliseconds by Drift's default `dateTime()` column. Enums are stored as their string value (e.g., `'prayed'`, `'kaza'`, `'pending_create'`). Booleans are stored as integers (0 / 1). JSON blobs (`metadataJson`) are stored as plain text.

### Schema version

Currently **v10**, with incremental `onUpgrade` migrations that apply only the missing changes:
- v1 → core tables (prayers, tracker, amal, dhikr, reading, reflection)
- v2 → dua tables
- v3 → reminder_rules table
- v4 → kaza tables
- v5 → app_settings table
- v6 → `anchor_prayer` + `anchor_offset` columns on reminder_rules
- v7 → `routine_slot` column on tracker_items
- v8 → tracker log snapshot columns for historical item/category metadata
- v9 → stats/calendar snapshot fields, `logged_at`, `completed_at`, kaza note support
- v10 → stats/calendar query indexes

---

## 3. Database Tables — Full Reference

### 3.1 `prayer_definitions`
Static seeded once. Defines the five prayers with their rakat counts.

| Column | Type | Notes |
|---|---|---|
| id | TEXT PK | e.g. `'fajr'` |
| prayer_name | TEXT UNIQUE | e.g. `'fajr'` |
| display_name_key | TEXT | l10n key |
| display_order | INT | 1–5 |
| fard_rakat | INT | |
| sunnah_before_rakat | INT | |
| sunnah_after_rakat | INT | |
| has_witr | BOOL | Isha only |
| witr_rakat | INT | |
| is_active | BOOL | |
| created_at / updated_at | DATETIME | |

### 3.2 `prayer_logs`
One row per prayer per calendar day. Unique constraint on `(prayer_date, prayer_name)`.

| Column | Type | Notes |
|---|---|---|
| id | TEXT PK | UUIDv4 |
| remote_id | TEXT? | Set after sync |
| user_id | TEXT? | Set after sync |
| prayer_date | DATETIME | Stored as date midnight UTC |
| prayer_name | TEXT | `fajr` / `dhuhr` / `asr` / `maghrib` / `isha` |
| fard_rakat | INT | |
| fard_status | TEXT | `not_marked` / `prayed` / `kaza` / `missed` / `excused` |
| punctuality_status | TEXT | `on_time` / `late_within_time` / `not_applicable` |
| jamaat_status | TEXT | `congregation` / `alone` / `not_applicable` |
| sunnah_before_rakat | INT | |
| sunnah_before_status | TEXT | `not_marked` / `prayed` |
| sunnah_after_rakat | INT | |
| sunnah_after_status | TEXT | |
| witr_rakat | INT | |
| witr_status | TEXT | |
| is_jumuah | BOOL | True for Friday Dhuhr when Jumuah mode is on |
| jumuah_status | TEXT | `not_marked` / `congregation` / `dhuhr_instead` / `missed` / `excused` / `pending` |
| note | TEXT? | Optional reflection |
| sync_status | TEXT | `local_only` / `pending_create` / `pending_update` / `pending_delete` / `synced` / `conflict` |
| created_at / updated_at | DATETIME | |
| deleted_at | DATETIME? | Soft delete |
| is_archived | BOOL | |
| logged_at | DATETIME? | When the prayer was marked |
| completed_at | DATETIME? | Set when the prayer reaches a completed equivalent state |

### 3.3 `tracker_categories`
User-defined categories per section (amal, dhikr, reading, reflection).

| Column | Type | Notes |
|---|---|---|
| id | TEXT PK | UUIDv4 |
| remote_id / user_id | TEXT? | Sync fields |
| section | TEXT | `amal` / `dhikr` / `reading` / `reflection` |
| name | TEXT | |
| description | TEXT? | |
| icon_key | TEXT | Token key mapped to IconData |
| color_token | TEXT | Design token name |
| sort_order | INT | |
| is_default | BOOL | True = seeded category |
| is_archived | BOOL | Soft archive |
| sync_status | TEXT | |
| created_at / updated_at / deleted_at | DATETIME | |

### 3.4 `tracker_items`
Individual tracker items (checklist, counter, numeric, dhikr, reading, reflection).

| Column | Type | Notes |
|---|---|---|
| id | TEXT PK | UUIDv4 |
| remote_id / user_id | TEXT? | Sync fields |
| section | TEXT | Which feature owns this item |
| category_id | TEXT FK → tracker_categories | |
| title | TEXT | |
| description | TEXT? | |
| tracker_type | TEXT | `boolean` / `counter` / `numeric` / `duration` / `enum_state` / `text_reflection` |
| target_value | REAL? | Numeric / counter target |
| unit | TEXT? | e.g. `pages` / `minutes` |
| icon_key / color_token | TEXT | |
| sort_order | INT | |
| is_default / is_favorite / is_archived | BOOL | |
| reminder_enabled | BOOL | Denormalized flag for UI |
| routine_slot | TEXT? | e.g. `after_fajr` / `morning` / `before_sleep` |
| metadata_json | TEXT? | JSON blob for extensibility (e.g. dua link source) |
| sync_status | TEXT | |
| created_at / updated_at / deleted_at | DATETIME | |

### 3.5 `daily_amal_logs`
One row per tracker item per day. Unique on `(tracker_item_id, log_date)`.

| Column | Type | Notes |
|---|---|---|
| id | TEXT PK | |
| tracker_item_id | TEXT FK → tracker_items | |
| log_date | DATETIME | Date midnight |
| is_completed | BOOL | |
| completed_value | REAL? | Numeric completion value for partial-progress items |
| target_value_snapshot | REAL? | Target value at log time |
| unit_snapshot | TEXT? | Unit at log time |
| tracker_type_snapshot | TEXT? | Tracker type at log time |
| item_title_snapshot | TEXT? | Item title at log time |
| category_name_snapshot | TEXT? | Category name at log time |
| icon_key_snapshot | TEXT? | Item icon token at log time |
| color_token_snapshot | TEXT? | Item color token at log time |
| logged_at | DATETIME? | When the log was written or corrected |
| completed_at | DATETIME? | When the item reached completion |
| note | TEXT? | |
| sync_status | TEXT | |

### 3.6 `dhikr_logs`
Counter logs. Unique on `(tracker_item_id, log_date)`.

| Column | Type | Notes |
|---|---|---|
| tracker_item_id | TEXT FK → tracker_items | |
| log_date | DATETIME | Date midnight |
| completed_count | INT | Total count today |
| session_count | INT | Count in current session (resets on close) |
| target_count | INT? | |
| item_title_snapshot | TEXT? | Item title at log time |
| category_name_snapshot | TEXT? | Category name at log time |
| icon_key_snapshot | TEXT? | Item icon token at log time |
| color_token_snapshot | TEXT? | Item color token at log time |
| unit_snapshot | TEXT? | Unit at log time, usually `times` |
| tracker_type_snapshot | TEXT? | Tracker type at log time |
| logged_at | DATETIME? | When the log was written or corrected |
| completed_at | DATETIME? | When completed count reached target |

### 3.7 `reading_logs`
Unique on `(tracker_item_id, log_date)`.

| Column | Type | Notes |
|---|---|---|
| tracker_item_id | TEXT FK → tracker_items | |
| log_date | DATETIME | Date midnight |
| pages_read | INT? | Historical reading quantity, if stored separately |
| minutes_read | INT? | Historical reading duration, if stored separately |
| progress_value | REAL? | Existing progress field |
| completed_value | REAL | Current completed value |
| target_value | REAL? | Target copied from item at write time in current local code |
| item_title_snapshot | TEXT? | Item title at log time |
| category_name_snapshot | TEXT? | Category name at log time |
| icon_key_snapshot | TEXT? | Item icon token at log time |
| color_token_snapshot | TEXT? | Item color token at log time |
| target_value_snapshot | REAL? | Target value at log time |
| unit_snapshot | TEXT? | Unit at log time |
| tracker_type_snapshot | TEXT? | Tracker type at log time |
| logged_at | DATETIME? | When the log was written or corrected |
| completed_at | DATETIME? | When progress reached target |
| note | TEXT? | |

### 3.8 `gunah_logs`
Private reflection. Unique on `(tracker_item_id, log_date)`. Sync disabled by default — `sync_status` stays `local_only` unless user explicitly opts in later.

| Column | Type | Notes |
|---|---|---|
| tracker_item_id | TEXT FK → tracker_items | |
| log_date | DATETIME | Date midnight |
| status | TEXT | Current reflection state, e.g. `clean_day`, `resisted`, `struggled` |
| intensity | INT? | 1–5 if used by the current reflection type |
| resistance_count | INT? | Resistance count for reflection tracking |
| is_private | BOOL | Private by default |
| item_title_snapshot | TEXT? | Item title at log time |
| category_name_snapshot | TEXT? | Category name at log time |
| icon_key_snapshot | TEXT? | Item icon token at log time |
| color_token_snapshot | TEXT? | Item color token at log time |
| tracker_type_snapshot | TEXT? | Tracker type at log time |
| logged_at | DATETIME? | When the log was written or corrected |
| completed_at | DATETIME? | When the status became a positive/completed equivalent |
| note | TEXT? | Private note; never synced unless reflection sync is explicitly enabled |

### 3.9 `dua_categories`
Seeded content. No `sync_status` or `user_id` — managed by app content team.

### 3.10 `dua_entries`
Curated duas. No sync columns. Has `arabic_text`, `transliteration`, `english_meaning`, `bangla_meaning`, `source_reference`, `benefit_note`. Seeded from Dart code on first run.

### 3.11 `dua_user_states`
Per-user state on each dua. Unique on `dua_id`. Has `is_favorite`, `personal_note`. Synced with user account.

### 3.12 `reminder_rules`
One rule per target (unique on `(target_type, target_id)`).

| Column | Notes |
|---|---|
| target_type | `amal` / `dhikr` / `reading` / `reflection` / `dua` |
| target_id | ID of the tracker item or dua |
| schedule_type | `fixed_time` / `before_prayer` / `after_prayer` |
| hour / minute | For fixed-time |
| days_of_week | Comma-separated weekday ints, null = every day |
| anchor_prayer | `fajr` / `dhuhr` / `asr` / `maghrib` / `isha` |
| anchor_offset | Minutes from prayer (positive = after, negative = before) |
| tone | `gentle` / `normal` / `strong` |
| is_enabled | BOOL |

### 3.13 `kaza_trackers`
Unique on `prayer_name`. One row per prayer. Tracks total pending, total completed, and optional daily target.

### 3.14 `kaza_logs`
Unique on `(prayer_name, log_date)`. Records how many kaza prayers were made up on a given day.

| Column | Type | Notes |
|---|---|---|
| prayer_name | TEXT | `fajr` / `dhuhr` / `asr` / `maghrib` / `isha` |
| log_date | DATETIME | Date midnight |
| count | INT | Number of kaza prayers completed that day |
| note | TEXT? | Optional note |
| logged_at | DATETIME? | When the kaza completion was recorded |

### 3.15 `app_settings`
Simple key-value store. Primary key is the string key.

| Key | What it holds |
|---|---|
| `prayer.jumuah_tracking_enabled` | `'true'` / `'false'` |
| `prayer.time.latitude` | Decimal string |
| `prayer.time.longitude` | Decimal string |
| `prayer.time.location_label` | Human label |
| `prayer.time.calculation_method` | Enum name |
| `prayer.time.madhab` | Enum name |
| `prayer.time.high_latitude_rule` | Enum name |
| `prayer.notify.last_window_day` | ISO date of last scheduled window |

---

## 4. ID Strategy

All primary keys are **UUIDv4 text strings**, generated client-side by `IdGenerator` before any database write. This means:
- Records exist in local DB before they are ever synced.
- No server round-trip is required to create a record.
- Duplicate prevention across devices is handled by the `remoteId` field once synced — the backend assigns a stable remote ID on first create, and subsequent syncs match on `remoteId`.

---

## 5. Seeded Content

On first app launch, `seedInitialData()` runs inside a transaction and inserts:
- Five prayer definitions (Fajr–Isha)
- Default tracker categories for each section (Amal, Dhikr, Reading, Reflection)
- Default Dua categories (Quranic, After Prayer, Morning Azkar, Evening Azkar, etc.)
- A small set of curated duas with Arabic, transliteration, English + Bangla meaning, and source reference

The seed checks `if (existing.isNotEmpty) return` so it runs exactly once.

---

## 6. Notifications — How They Work (No FCM Currently)

All notifications are **100% local** using `flutter_local_notifications` + Android `AlarmManager`. There is no Firebase Cloud Messaging or any server push at this stage.

### 6.1 Fixed-time reminders (`ReminderNotificationService`)

When a user saves a fixed-time reminder:
1. `reminderNotificationService.scheduleReminder(rule)` is called.
2. If `days_of_week` is empty → `zonedSchedule` with `AndroidScheduleMode.exactAllowWhileIdle` + `DateTimeComponents.time` (fires daily at the same clock time).
3. If `days_of_week` has values → one `zonedSchedule` per weekday, each with `DateTimeComponents.dayOfWeekAndTime` (fires weekly on that day).
4. Notification IDs are deterministic integers derived from `ruleId` (+ weekday for weekly rules) so cancellation is idempotent.

These alarms survive device restart on Android 12+ only if the `SCHEDULE_EXACT_ALARM` or `USE_EXACT_ALARM` permission is granted. On Android 13+ the `POST_NOTIFICATIONS` permission must also be granted (handled by the permission flow in the reminder sheet).

### 6.2 Prayer-relative reminders (`PrayerNotificationScheduler`)

When prayer-relative reminders exist and prayer settings (location) are configured:
1. The scheduler fetches daily prayer times from **AlAdhan API** (`api.aladhan.com/v1/timings/DD-MM-YYYY`) for each day in the window.
2. It schedules individual `zonedSchedule` alarms at `prayerTime ± offsetMinutes` for each day.
3. **Rolling 7-day window**: on each app open, if the current day differs from the last scheduled window day (stored in `app_settings`), the old window is cancelled and a fresh 7-day window is scheduled.
4. Window cancellation cancels: default prayer notifications, dhikr reminder notifications, and all user prayer-relative rule notifications.
5. **Force-reschedule**: when the user saves new prayer location or calculation settings, `scheduleIfNeeded(force: true)` is called immediately, bypassing the once-per-day guard so notifications shift to the new prayer times right away.
6. When a user saves a new prayer-relative rule, `scheduleRuleForDays(rule, settings, daysAhead: 2)` immediately schedules the next 2 days without waiting for the next window rebuild.

### 6.3 Default automatic reminders (no user action needed)

The scheduler also adds default notifications that fire without any user configuration:
- **Default prayer notifications** — fires a few minutes after each prayer (Fajr +5 min, Dhuhr +60 min, Asr +15 min, Maghrib +10 min, Isha +30 min).
- **Morning dhikr** — Fajr + 30 minutes.
- **Evening dhikr** — Maghrib + 30 minutes.

These require prayer location to be configured.

### 6.4 Notification channels (Android)

| Channel ID | Name | Used for |
|---|---|---|
| `prayer_times` | Prayer times | Prayer notifications + prayer-relative reminders |
| `dhikr_times` | Dhikr reminders | Morning/evening azkar |
| `amal_tracker_reminders` | Amal reminders | Fixed-time user reminders |

### 6.5 FCM — current status

**Not implemented.** FCM would be added in Phase 8 for:
- Re-engagement push notifications (e.g. "You haven't logged today")
- Announcements (app updates, Ramadan mode activation)
- Synced reminder delivery as a fallback when local alarms are killed by aggressive battery optimizers (MIUI, One UI, etc.)

When FCM is added, the backend will send the FCM token to the server on login, and the server will send targeted pushes. Local alarms remain the primary delivery path; FCM is a fallback and augmentation only.

---

## 7. Backend Implementation Plan

The backend does not exist yet. This section is the full design plan.

---

### 7.1 Stack

| Layer | Technology | Reason |
|---|---|---|
| Runtime | Node.js + TypeScript | Familiar ecosystem, strong typing, large package support |
| Framework | NestJS | Modular monolith, dependency injection, guards/interceptors for auth, well-tested |
| Primary database | PostgreSQL (Supabase) | Relational, strong JSONB support, row-level security, free tier |
| ORM | Prisma | Type-safe schema + migrations, works well with NestJS |
| Auth | Supabase Auth | Email/password + Google sign-in, handles JWT issuance and refresh |
| File/content storage | Supabase Storage | For any future content assets |
| Cache / queues | Redis (Upstash or self-hosted) | Session cache, future BullMQ job queues for batch sync |
| Push notifications | Firebase Admin SDK | FCM token management and push delivery |
| Deployment | Railway or Render (initial) → AWS/GCP later | Simple deploy for early scale, migrate when needed |

---

### 7.2 Authentication

#### Flow

1. User opens app for the first time → uses app fully offline without an account.
2. User taps "Sign in / Back up data" in Settings.
3. Options: **Email + password** or **Continue with Google**.
4. Supabase Auth handles sign-in, issues a JWT access token (1 hour) and a refresh token (30 days).
5. Flutter app stores tokens in `flutter_secure_storage` (Android Keystore-backed encrypted storage). Never stored in shared preferences or plain files.
6. Every API call includes `Authorization: Bearer <access_token>` header.
7. NestJS backend verifies the JWT using Supabase's JWKS endpoint — no secret sharing needed.
8. Refresh is handled by the Flutter Supabase SDK automatically.

#### Anonymous-first model

- All data created offline has `user_id = null` and `sync_status = 'local_only'`.
- On first login, the app triggers a **claim operation**: all `local_only` and `pending_*` records get their `user_id` set to the authenticated user ID and `sync_status` promoted to `pending_create`.
- The sync engine then uploads them.

#### Account model

| Field | Notes |
|---|---|
| id | Supabase Auth UUID |
| email | |
| display_name | Optional |
| created_at | |
| is_active | Soft disable |
| sync_enabled | Toggleable per user |
| reflection_sync_enabled | Separate flag — muhasabah/gunah data syncs only if this is explicitly enabled |

---

### 7.3 Backend Module Structure (NestJS)

```
src/
  auth/          JWT guard, Supabase token verification
  users/         Profile, settings, FCM token registration
  sync/          Sync ingest endpoint, conflict resolution, outbox
  prayer/        PrayerLog CRUD + bulk sync
  tracker/       TrackerCategory + TrackerItem CRUD + bulk sync
  amal/          DailyAmalLog sync
  dhikr/         DhikrLog sync
  reading/       ReadingLog sync
  reflection/    GunahLog sync (private, gated by reflection_sync_enabled)
  kaza/          KazaTracker + KazaLog sync
  dua/           DuaUserState sync + curated content delivery
  reminders/     ReminderRule sync
  content/       Curated dua + motivation card delivery (read-only, no user data)
  notifications/ FCM token store + push dispatch
  common/        Guards, interceptors, pipes, base response shapes
```

---

### 7.4 Sync Architecture

#### Principle

- The app is **offline-first**. Every write happens locally first.
- The backend is the **durable backup**, not the source of truth during normal use.
- Sync is **bidirectional** but append/merge-heavy, not lock-based.

#### Sync status column

Every syncable table has a `sync_status` column with these values:

| Value | Meaning |
|---|---|
| `local_only` | Created before user had an account |
| `pending_create` | Needs to be POSTed to backend |
| `pending_update` | Needs to be PATCHed to backend |
| `pending_delete` | Needs to be soft-deleted on backend |
| `synced` | Matches backend |
| `conflict` | Server version differs — requires user or automatic resolution |

#### Sync outbox pattern

When the user is offline and makes changes, records are written locally with `pending_*` status. An outbox is conceptually the set of all rows where `sync_status != 'synced' AND sync_status != 'local_only'`.

On reconnect (or app foreground), the sync engine:
1. Fetches all `pending_create` rows → POST to `/sync/ingest` in batches of 100.
2. Fetches all `pending_update` rows → PATCH in batches.
3. Fetches all `pending_delete` rows → soft-delete via PATCH in batches.
4. Pulls server changes since `last_sync_timestamp` → merges into local DB.
5. Marks all successfully processed rows as `synced`.

#### Server-side sync endpoint

`POST /sync/ingest` accepts:

```json
{
  "table": "prayer_logs",
  "records": [...],
  "lastSyncAt": "2026-05-17T10:00:00Z"
}
```

Returns:
```json
{
  "accepted": [...remoteIds],
  "conflicts": [...{localId, serverVersion}],
  "serverChanges": [...rows modified after lastSyncAt]
}
```

#### Sync ingest DTOs for stats-ready logs

The future sync DTOs must accept, persist, and return the local stats snapshot fields exactly as nullable values. The backend should not derive these from live `tracker_items` during ingest because that would reintroduce historical drift when a user later edits an item.

Shared tracker-log snapshot fields:

```ts
type TrackerLogSnapshotDto = {
  itemTitleSnapshot?: string | null;
  categoryNameSnapshot?: string | null;
  iconKeySnapshot?: string | null;
  colorTokenSnapshot?: string | null;
  trackerTypeSnapshot?: string | null;
  unitSnapshot?: string | null;
  loggedAt?: string | null;      // ISO timestamptz
  completedAt?: string | null;   // ISO timestamptz
};
```

Per-table DTO additions:

| Table | DTO fields |
|---|---|
| `daily_amal_logs` | `completedValue?: number \| null`, `targetValueSnapshot?: number \| null`, plus all shared tracker-log snapshot fields |
| `dhikr_logs` | all shared tracker-log snapshot fields |
| `reading_logs` | `targetValueSnapshot?: number \| null`, plus all shared tracker-log snapshot fields |
| `reflection_logs` / `gunah_logs` | shared fields except `unitSnapshot`; reflection notes remain gated by `reflection_sync_enabled` |
| `prayer_logs` | `loggedAt?: string \| null`, `completedAt?: string \| null` |
| `kaza_logs` | `loggedAt?: string \| null`, `note?: string \| null` |

`serverChanges` responses must include the same fields so a second device can preserve the original historical snapshot instead of reconstructing it from current tracker item metadata.

#### Conflict resolution

Conflicts happen when the same record is modified both locally and on the server between syncs (e.g., two devices). Resolution rules:

| Table | Strategy |
|---|---|
| `prayer_logs` | Last-write-wins by `updated_at` |
| `daily_amal_logs` | Last-write-wins |
| `dhikr_logs` | Merge: take `max(completed_count)` from both versions |
| `kaza_logs` | Last-write-wins |
| `tracker_items` | Last-write-wins (config rarely conflicts) |
| `dua_user_states` | Last-write-wins |
| `reminder_rules` | Last-write-wins |

Conflict rows are flagged `sync_status = 'conflict'` locally. A future UI can surface them; for now automatic resolution handles them silently.

---

### 7.5 PostgreSQL Schema Design

Every user-owned table follows this pattern:

```sql
CREATE TABLE prayer_logs (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  local_id     TEXT NOT NULL,          -- the app's local UUIDv4
  user_id      UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  prayer_date  DATE NOT NULL,
  prayer_name  TEXT NOT NULL,
  fard_status  TEXT NOT NULL DEFAULT 'not_marked',
  -- ... all other columns ...
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at   TIMESTAMPTZ,           -- soft delete
  UNIQUE (user_id, prayer_date, prayer_name)
);

-- Row-level security: users can only read/write their own rows
ALTER TABLE prayer_logs ENABLE ROW LEVEL SECURITY;
CREATE POLICY "users own their prayer logs"
  ON prayer_logs FOR ALL
  USING (auth.uid() = user_id);
```

#### Stats-ready historical snapshot columns

The remote PostgreSQL schema should mirror the local Drift stats-ready log fields. These fields are nullable so older offline records can sync without migration failures, and so backfill can fill best-available current values only when true historical values are missing.

```sql
-- daily_amal_logs
completed_value        NUMERIC,
target_value_snapshot  NUMERIC,
unit_snapshot          TEXT,
tracker_type_snapshot  TEXT,
item_title_snapshot    TEXT,
category_name_snapshot TEXT,
icon_key_snapshot      TEXT,
color_token_snapshot   TEXT,
logged_at              TIMESTAMPTZ,
completed_at           TIMESTAMPTZ;

-- dhikr_logs
item_title_snapshot    TEXT,
category_name_snapshot TEXT,
icon_key_snapshot      TEXT,
color_token_snapshot   TEXT,
unit_snapshot          TEXT,
tracker_type_snapshot  TEXT,
logged_at              TIMESTAMPTZ,
completed_at           TIMESTAMPTZ;

-- reading_logs
item_title_snapshot    TEXT,
category_name_snapshot TEXT,
icon_key_snapshot      TEXT,
color_token_snapshot   TEXT,
target_value_snapshot  NUMERIC,
unit_snapshot          TEXT,
tracker_type_snapshot  TEXT,
logged_at              TIMESTAMPTZ,
completed_at           TIMESTAMPTZ;

-- reflection_logs (local table name: gunah_logs)
item_title_snapshot    TEXT,
category_name_snapshot TEXT,
icon_key_snapshot      TEXT,
color_token_snapshot   TEXT,
tracker_type_snapshot  TEXT,
logged_at              TIMESTAMPTZ,
completed_at           TIMESTAMPTZ;

-- prayer_logs
logged_at              TIMESTAMPTZ,
completed_at           TIMESTAMPTZ;

-- kaza_logs
logged_at              TIMESTAMPTZ,
note                   TEXT;
```

Recommended date-range indexes for future stats/calendar queries:

```sql
CREATE INDEX idx_prayer_logs_user_prayer_date
  ON prayer_logs (user_id, prayer_date);
CREATE INDEX idx_daily_amal_logs_user_log_date
  ON daily_amal_logs (user_id, log_date);
CREATE INDEX idx_dhikr_logs_user_log_date
  ON dhikr_logs (user_id, log_date);
CREATE INDEX idx_reading_logs_user_log_date
  ON reading_logs (user_id, log_date);
CREATE INDEX idx_reflection_logs_user_log_date
  ON reflection_logs (user_id, log_date);
CREATE INDEX idx_kaza_logs_user_log_date
  ON kaza_logs (user_id, log_date);
```

Key design decisions:
- `local_id` stores the app's UUID so the server can match incoming records to existing rows on re-sync.
- Row-level security (RLS) is enabled on all user tables via Supabase's `auth.uid()` function. This means even a compromised API key cannot leak another user's data.
- Curated content tables (`dua_entries`, `dua_categories`, `motivation_cards`) have no `user_id` and are read-only to all authenticated users via a separate RLS policy.
- Reflection/gunah data has RLS + a server-side check: if `user.reflection_sync_enabled = false`, the sync endpoint rejects those records with a 403.
- Snapshot columns are treated as persisted facts. Sync ingest must store client-provided snapshot values and return them as-is on pull; it should not overwrite them from current tracker metadata.

---

### 7.6 Curated Content Delivery

Duas, motivation cards, prayer hadith cards, and starter templates are managed server-side and delivered as versioned bundles.

Flow:
1. Initial content is seeded into the app itself (Dart seed files) for zero-network offline use.
2. The backend exposes `GET /content/duas?since=<version>` and `GET /content/cards?since=<version>`.
3. On app start (once per day), the app calls these endpoints if online.
4. New or updated content records are upserted into local `dua_entries` / `motivation_cards` tables.
5. The app never deletes curated content the user may have favorited.

Content is version-controlled by a `content_version` integer. The app stores the last fetched version in `app_settings` and only fetches diffs.

---

### 7.7 FCM (Firebase Cloud Messaging)

FCM is a **Phase 8 addition**, not in the current build.

When implemented:

1. On app start (after login), call `FirebaseMessaging.instance.getToken()` and POST the token to `PATCH /users/me/fcm-token`.
2. The server stores the token in a `user_fcm_tokens` table (one row per user-device pair).
3. The backend uses Firebase Admin SDK to send targeted push messages.

**Planned FCM use cases:**

| Use case | Trigger |
|---|---|
| Daily re-engagement | Server cron: if user has not logged today by 8 PM local time, send a soft nudge |
| Ramadan mode activation | Server sends push when Ramadan begins in user's timezone |
| Content update available | When new duas / cards are published |
| Sync completed on another device | When a conflicting sync is resolved server-side |
| Alarm backup delivery | When local `AlarmManager` is killed by battery optimizer, FCM high-priority message re-triggers the reminder locally |

Local `AlarmManager` alarms remain the **primary** notification delivery path. FCM is the fallback and augmentation layer — it never replaces local alarms because FCM delivery is not guaranteed.

---

### 7.8 Privacy Rules

- Muhasabah/gunah logs are `local_only` by default. They are only sent to the server if the user explicitly enables "Sync private reflection" in Settings. This setting is stored both locally and on the backend user profile.
- All sync traffic is over HTTPS/TLS.
- JWT tokens are stored in Android Keystore via `flutter_secure_storage`.
- The server never logs request bodies containing user amal data.
- Users can delete their account from Settings, which triggers a `DELETE /users/me` that cascades to all their data on the server via PostgreSQL foreign key cascade.

---

### 7.9 Implementation Phases

| Phase | What | When |
|---|---|---|
| Backend Phase 1 | NestJS project scaffold, Supabase Auth integration, JWT guard, user profile endpoint | After MVP app features are stable |
| Backend Phase 2 | Sync ingest endpoint, prayer_logs sync, daily_amal_logs sync | After Phase 1 |
| Backend Phase 3 | Full sync for all tables, conflict resolution, pull server changes | After Phase 2 |
| Backend Phase 4 | Content delivery API (duas, motivation cards) | Parallel with Phase 2/3 |
| Backend Phase 5 | FCM token management, re-engagement push, alarm backup | After sync is stable |
| Backend Phase 6 | Rate limiting, abuse protection, Sentry backend monitoring | Before public launch |
| Backend Phase 7 | Analytics, admin dashboard (separate project) | Post-launch |
