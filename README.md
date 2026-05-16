# Islamic Amal Tracker v2

Islamic Amal Tracker v2 is a planned rebuild of Amal Tracker as an offline-first, dynamic Islamic habit and worship companion.

The goal is to let users track prayers, daily amals, dhikr, Quran reading, duas, kaza prayers, reminders, and private self-reflection through one flexible tracker engine instead of many hard-coded screens.

## Current Direction

- Android-first Flutter app.
- Offline-first local storage with optional online account backup and sync.
- Dynamic custom categories, tracker items, targets, counters, notes, reminders, icons, and themes.
- Prayer tracking with fard, sunnah, jamaat, late, missed, and kaza states.
- Dua library and routine builder using manually curated content.
- No admin panel in the first build; admin/CMS will be built later.
- AI features are planned for a later phase after the core product and curated content are stable.

## Planned Stack

- Mobile: Flutter, Dart, Riverpod, GoRouter, Drift/SQLite.
- Backend: NestJS, TypeScript, PostgreSQL/Supabase, Prisma.
- Notifications: Flutter local notifications first, Firebase Cloud Messaging later.
- Jobs: Redis and BullMQ later for background processing.
- Observability: Sentry.

## Current Foundation

The Flutter foundation has started directly in this repository root.

- Android-only Flutter scaffold.
- Riverpod app root.
- GoRouter shell with core sections: Today, Prayer, Amal, Dhikr, Dua, Settings.
- English and Bangla localization setup.
- Semantic theme token foundation with 10 Islamic theme presets.
- Settings theme picker with preview swatches.
- Drift/SQLite local database foundation.
- Sync-ready schema fields for future optional backup/sync.
- Seed helpers for fixed prayer definitions and default dynamic categories.
- Prayer and tracker repository layer.
- Today screen reads seeded local prayer/category data.
- Prayer tracker screen is data-backed with date navigation, fixed five prayer logs, fard status tracking, jamaat/alone, sunnah before/after, Witr, notes, progress summary, and a theme-token Islamic visual style.
- Dhikr tracker screen is data-backed with date navigation, custom dhikr items, optional targets, quick counter actions, reset, edit/remove flows, and theme-token progress UI.
- Dua library is data-backed with curated offline Quranic duas, categories, search, favorites, detail sheets, source metadata, and personal notes.
- Reading tracker is data-backed with date navigation, reading plans, flexible units/types, daily progress logging, notes, and remove flows.
- Reflection tracker is data-backed with private, mercy-focused growth items, daily status logging, resistance count, notes, and local-first privacy defaults.
- Daily Amal screen lists local checkbox items.
- Add Daily Amal bottom sheet creates local checkbox tracker items.
- Daily Amal checkbox changes are stored in local daily logs.
- Daily Amal is now a checklist-first screen with overall progress and optional category filters only for categories that contain active items.
- Daily Amal supports custom item/category create/edit flows, user-facing Remove actions, and soft-delete history preservation internally.
- Daily Amal includes optional preset packs for quickly adding starter routines.
- Local reminders with a sync-ready reminder table, Android local notifications, timezone-aware scheduling, and shared reminder controls across Daily Amal, Dhikr, Reading, Reflection, and Dua.
- Reports screen with offline daily section progress, weekly/monthly consistency, and mercy-based comeback streak metrics.
- Tests for database seeds, repositories, and the settings/theme shell.

## Development Commands

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Theme Presets

- Minimal White
- Soft Green
- Ivory Gold
- Black Gold
- Ramadan Ember
- Mosque Aqua
- Emerald Ember
- Deep Teal Night
- Manuscript Sepia
- Lantern Gold

## Repository Status

Implementation has begun with the mobile app foundation, local database schema, repository layer, data-backed Today, Prayer, Daily Amal, Dhikr, Dua, Reading, Reflection, local reminders across the major tracker/content sections, and Reports. The next major step is Kaza/Jumuah support and a routine builder.
