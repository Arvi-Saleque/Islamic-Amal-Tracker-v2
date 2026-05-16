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

## Repository Status

This repository currently contains planning material for the v2 rebuild. Implementation will begin after the architecture and MVP scope are finalized.
