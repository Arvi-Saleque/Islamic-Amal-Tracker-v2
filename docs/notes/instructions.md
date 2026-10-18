# Implementation Instructions For Copilot And Coding Agents

These rules must be followed whenever implementing Islamic Amal Tracker v2.

## Core Working Rules

1. Work in small, complete portions.
   - Finish one focused change at a time.
   - Commit after each meaningful small portion.
   - Push every completed commit to GitHub.
   - Do not keep large uncommitted work sitting locally.

2. Keep `memory.md` updated at all times.
   - Update it after every implemented portion.
   - Record what changed, why it changed, current status, important decisions, and next recommended step.
   - A new developer or AI agent should be able to read `memory.md` and understand the project state without guessing.

3. Never overwrite or remove user work without permission.
   - Check `git status` before editing.
   - If files have unexpected changes, understand them before modifying the same area.
   - Do not use destructive git commands such as `git reset --hard` or `git checkout --` unless the user clearly asks.

4. Prefer implementation over theory once the task is clear.
   - Read relevant files first.
   - Follow existing project decisions.
   - Make the smallest safe change that completes the requested work.

5. Keep documentation alive.
   - Update `README.md` when project setup, commands, architecture, or scope changes.
   - Update `instructions.md` if the team changes implementation rules.
   - Update `memory.md` after every work session.

## Git Rules

1. Use `main` as the primary branch unless the user asks otherwise.
2. Commit messages should be short and clear.
   - Good: `Add Flutter app scaffold`
   - Good: `Implement local tracker schema`
   - Bad: `changes`
3. Before committing:
   - Run relevant tests/checks when available.
   - Check `git status --short`.
   - Review the exact files being committed.
4. After committing:
   - Push to `origin main`.
   - Confirm the working tree is clean.

## Product Direction

1. Build Android first.
2. Build offline-first.
3. Allow optional online accounts for backup and sync.
4. Do not build the admin panel in the first implementation stage.
5. AI features are later-phase features, not MVP features.
6. The app must support English and Bangla.
7. Sensitive muhasabah/gunah data must be privacy-first and should be local-only by default unless the user explicitly enables sync later.

## Architecture Rules

1. The app must be dynamic, not hard-coded.
   - Users can create, edit, delete, reorder, and customize tracker items.
   - Categories, icons, colors, targets, reminders, schedules, and notes must be configurable.

2. Use one tracker engine with specialized views.
   - Prayer, amal, dhikr, reading, dua, kaza, and muhasabah should share core tracking concepts where possible.
   - Avoid building disconnected mini-apps for each section.

3. Split definitions from logs.
   - Definitions describe what the user tracks.
   - Logs record what happened on a specific day/time.

4. Keep feature-first module boundaries.
   - Mobile features should be organized by domain.
   - Backend modules should remain clean and modular.

5. Prefer simple modular monolith architecture before microservices.
   - Extract workers/jobs later only when needed.
   - Do not introduce distributed complexity early.

## Theme And UI Rules

1. No raw hard-coded colors, fonts, spacing, radius, shadows, or repeated style constants in feature screens.
2. Use semantic design tokens everywhere.
3. Build a proper theme system before building many screens.
4. Initial theme direction:
   - Minimal White
   - Soft Green
   - Ivory Gold
   - Black Gold
5. UI should be calm, polished, respectful, and easy to use daily.
6. Avoid shame-based language, especially in gunah/muhasabah features.

## Content Rules

1. Quran, hadith, and dua content must be manually curated.
2. The first version should use seed files or bundled reviewed content.
3. Do not invent Islamic content.
4. Every dua, ayah, or hadith card should have source/reference metadata when possible.
5. AI, when added later, must only search approved curated content and must not act like a scholar or mufti.

## Offline And Sync Rules

1. The app must work without internet.
2. Local storage is the source of truth on the device.
3. User actions such as prayer logs, dhikr counts, and tracker updates must persist immediately.
4. Sync is optional and should not block local app usage.
5. Use stable IDs and an outbox/sync queue for future online backup.

## Testing Rules

1. Add tests for risky logic.
2. Important areas to test:
   - tracker item validation
   - daily logs
   - prayer status logging
   - reminder generation
   - streak/consistency calculations
   - sync conflict handling
   - theme switching
3. Run relevant tests before every commit once test commands exist.
4. If tests cannot be run, mention that clearly in `memory.md`.

## Expected Implementation Order

1. Project scaffolding and documentation.
2. Flutter app foundation.
3. Theme/token system.
4. Local database and tracker engine.
5. Prayer tracker.
6. Dhikr and dynamic amal tracking.
7. Dua library from seeded content.
8. Reminder system.
9. Optional auth and sync.
10. Streaks, templates, reports, widgets, Ramadan/Jummah modes.
11. AI features after the core product is stable.

## Session Completion Checklist

Before ending any implementation session:

1. Confirm what changed.
2. Update `memory.md`.
3. Run relevant checks if available.
4. Commit the completed portion.
5. Push to GitHub.
6. Confirm `git status --short --branch` is clean.
