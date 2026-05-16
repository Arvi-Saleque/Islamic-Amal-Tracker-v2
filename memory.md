# Project Memory

This file must be updated after every implementation session.

## Current Status

- Repository initialized and pushed to GitHub.
- Planning files are committed.
- `README.md` and `.gitignore` exist.
- `instructions.md` has been added to define implementation rules for future work.
- Admin panel is intentionally skipped for the first implementation stage.
- Flutter app scaffold has been created directly in the repository root.
- Android package/application ID is `com.arvisaleque.islamic_amal_tracker_v2`.
- Initial app shell, routing, localization, and theme token foundation are implemented.
- Theme system now includes 10 Islamic theme presets with a Settings theme picker.
- Drift/SQLite local database foundation is implemented with sync-ready tables.
- Prayer and tracker repositories are implemented.
- Today screen now reads real local database data after seeding.
- Prayer tracker screen is implemented with selected-date navigation, fixed five prayer logs, fard status controls, jamaat/alone, sunnah before/after, Witr, notes, progress summary, and a theme-token Islamic visual style.
- Dhikr tracker screen is implemented with selected-date navigation, dynamic custom dhikr items, optional targets, quick counter actions, reset, edit/remove, and theme-token progress UI.
- Daily Amal screen can create local checkbox items and mark them done/not done.
- Daily Amal is now checklist-first with overall progress, optional category filters only for categories that contain active items, and no empty default category clutter.
- Daily Amal items and categories can be created, edited, and removed from the UI while preserving old logs internally.
- Daily Amal has optional preset packs for quickly adding starter routines.
- Daily Amal screen has been visually redesigned: centered header with subtitle and tune menu (presets + manage categories), pill-style category chips with icons, decorated progress hero card with mosque silhouette + gradient progress bar with star marker, timeline-style item list (connector line + circular check + icon avatar + status pill), and a large gradient "Add new amal" pill button replaces the FAB. All visuals use theme tokens and `ColorScheme` so they adapt across the 10 themes.
- Dua library, Reading tracker, and private Reflection/Gunah tracker are implemented with local repositories, localized UI, and tests.
- Local reminders are implemented across Daily Amal, Dhikr, Reading, Reflection, and Dua with one shared reminder UI and theme-consistent section accents.

## Key Product Decisions

- Android-first launch.
- Offline-first app behavior.
- Optional online accounts for backup and sync.
- English and Bangla support.
- No admin panel in MVP.
- Manual curated content through seed files or bundled content first.
- AI features are later-phase features.
- Sensitive muhasabah/gunah tracking should be privacy-first and local-only by default.
- Keep the final theme set focused around 8-10 high-quality Islamic palettes; skip duplicate/similar palettes instead of adding every reference image.
- UI surfaces and progress styling must use theme tokens/color scheme so all themes stay visually coherent.

## Current Recommended Next Step

Start the reports/streaks phase with mercy-based daily, weekly, and monthly progress summaries.

## Work Log

### 2026-05-16

- Created initial repository commit with planning files, `.gitignore`, and `README.md`.
- Added `instructions.md` for future Copilot/agent implementation rules.
- Added this `memory.md` file as the persistent project memory.
- Created Android-first Flutter scaffold in the `IAM v2` root folder, not a nested project folder.
- Added Riverpod, GoRouter, Flutter localization, and `intl`.
- Replaced the generated counter app with an Amal Tracker app shell.
- Added six foundation sections: Today, Prayer, Amal, Dhikr, Dua, and Settings.
- Added English and Bangla ARB localization files plus generated localization classes.
- Added semantic theme tokens and four theme presets: Minimal White, Soft Green, Ivory Gold, and Black Gold.
- Updated Android app label to `Amal Tracker` and application ID to `com.arvisaleque.islamic_amal_tracker_v2`.
- Added a widget test for the foundation shell.
- Verification completed: `flutter analyze` passed and `flutter test` passed.
- Expanded the theme system to 10 presets: Minimal White, Soft Green, Ivory Gold, Black Gold, Ramadan Ember, Mosque Aqua, Emerald Ember, Deep Teal Night, Manuscript Sepia, and Lantern Gold.
- Added a Settings theme picker with color swatches so themes can be selected in-app.
- Skipped repeated/similar palette references instead of adding duplicate theme variants.
- Verification completed after theme work: `flutter analyze` passed and `flutter test` passed.
- Added Drift/SQLite packages and generated the first local database layer.
- Added schema enums for sync, prayer, punctuality, jamaat, sunnah, Witr, Jumuah, tracker sections/types, reading units, and gunah statuses.
- Added local tables for `prayer_definitions`, `prayer_logs`, `tracker_categories`, `tracker_items`, `daily_amal_logs`, `dhikr_logs`, `reading_logs`, and `gunah_logs`.
- Prayer schema now supports fixed five prayers, detailed fard status, punctuality, jamaat, sunnah before/after, Witr under Isha, and Jumuah-ready fields.
- Dynamic tracker schema now supports Daily Amal checkbox items, Dhikr counters with optional targets, Reading progress, and private Gunah/Muhasabah reflection logs.
- User-created/log tables include sync-ready fields such as `remote_id`, `user_id`, `sync_status`, `deleted_at`, and archive flags where applicable.
- Added seed helpers for five prayer definitions and default categories for Daily Amal, Dhikr, Reading, and Gunah.
- Added database tests covering prayer seeds, category seeds, default sync-ready prayer log states, and open-ended dhikr counters.
- Verification completed after database work: `flutter analyze` passed and `flutter test` passed.
- Added shared helpers for local date normalization and UUID generation.
- Added `PrayerRepository` for reading prayer definitions, creating today's fixed prayer logs, watching today's prayer logs, and updating fard status with punctuality/jamaat details.
- Added `TrackerRepository` for reading categories/items, creating categories/items, archiving tracker items, and marking daily amal completion.
- Connected the Today tab to real local data: database seeding, today's prayer logs, and default category counts for Daily Amal, Dhikr, Reading, and Gunah.
- Kept the Settings/theme widget test database-free and added repository tests for prayer log creation/status updates, daily amal completion, and archive-with-history behavior.
- Verification completed after repository/Today work: `flutter analyze` passed and `flutter test` passed.
- Added the first real Daily Amal screen for dynamic checkbox items.
- Added an Add Daily Amal bottom sheet with item name and category selection from seeded local categories.
- Connected the Amal tab to local tracker items and daily amal logs.
- Users can mark Daily Amal items done/not done; changes are stored through `TrackerRepository.setDailyAmalCompletion`.
- Added English and Bangla strings for the Daily Amal create flow.
- Verification completed after Daily Amal UI work: `flutter analyze` passed and `flutter test` passed.
- Enhanced Daily Amal page with an overall progress card, horizontal category filter chips, per-category progress bars, and polished checklist cards.
- The enhanced Amal UI uses `ColorScheme` and `AppThemeTokens` rather than fixed palette values so it adapts across all 10 themes.
- Added English and Bangla strings for Daily Amal progress/category UI.
- Verification completed after Amal UI enhancement: `flutter analyze` passed and `flutter test` passed.
- Added repository support for updating categories, archiving categories with their active items, and updating tracker items.
- Added Daily Amal item edit/archive actions from each item card.
- Reused the Daily Amal form for both create and edit flows.
- Added a Daily Amal category manager with add/edit/archive actions.
- Archive behavior keeps existing daily logs/history intact.
- Added English and Bangla strings for Daily Amal management confirmations and forms.
- Added repository tests for item update and category archive behavior.
- Verification completed after Daily Amal management work: `flutter analyze` passed and `flutter test` passed.
- Simplified Daily Amal back to a daily checklist-first UI based on latest product direction.
- Removed the main-page category management button and kept category management inside the add/edit flow.
- Category chips now appear only for categories that contain active checklist items; empty seeded categories are hidden from the main checklist UI.
- Removed per-category progress cards from the main Daily Amal screen.
- Changed frontend wording from Archive to Remove while keeping internal soft-delete/archive behavior to preserve history and future sync safety.
- Added three optional Daily Amal preset packs: Beginner Daily Amal, Sunnah Routine, and Quran Starter.
- Added `TrackerRepository.getItems` plus a repository test confirming removed items are hidden from active item reads.
- Verification completed after Daily Amal simplification: `flutter analyze` passed and `flutter test` passed.
- Redesigned Daily Amal screen visuals to match the new design reference: pill chips with icons, decorated hero progress card with mosque silhouette and star-marker progress bar, timeline-style item rows with circular check + status pill, and a gradient pill "Add new amal" button at the bottom (FAB removed).
- Replaced the in-screen actions row with a tune-icon menu in the header containing "Add from presets" and "Manage categories".
- Added new localization keys: `addNewAmal`, `done`, `pending`, `onPathOfPleasure`, `amongTotalAmal` (EN + BN); regenerated AppLocalizations via `flutter gen-l10n`.
- All redesigned widgets use `AppThemeTokens` and `ColorScheme` only — no hardcoded palette values — so the new look adapts across all 10 themes.
- Verification completed after Daily Amal redesign: `flutter gen-l10n` succeeded and `flutter analyze` reported no issues.
- Added a dedicated `PrayerScreen` and routed the Prayer tab to it.
- Prayer screen now ensures local prayer logs exist for the selected date, supports previous/next/today date navigation, and displays the fixed five prayers in proper prayer order.
- Added Prayer progress summary for fard completed, kaza, and missed counts.
- Added per-prayer controls for fard on-time/late/kaza/missed/excused, jamaat vs alone when fard is prayed, sunnah before/after, Witr for Isha, and notes.
- Extended `PrayerRepository` with update methods for sunnah before, sunnah after, Witr, and notes.
- Added English and Bangla localization keys for Prayer screen labels and regenerated localization classes.
- Added repository tests for sunnah/Witr/note updates and blank note clearing.
- Verification completed after Prayer tracker work: `flutter analyze` passed and `flutter test` passed.
- Restyled the Prayer tracker to match the provided reference direction: expressive mosque header, decorative selected-date panel, rich progress card, checklist divider, compact prayer rows, and one expanded prayer detail card at a time.
- Added theme-consistent Prayer visuals using only `ColorScheme` and `AppThemeTokens` for background gradients, borders, status orbs, metric chips, selected controls, and note cards.
- Added an expanded-card controller so the screen behaves like a focused checklist rather than showing all controls at once.
- Verification completed after Prayer visual restyle: `flutter analyze` passed and `flutter test` passed.
- Added Dhikr repository log support: watch daily dhikr logs, increment/decrement counts, set/reset count, keep optional target count, update sync status, and clamp negative counts to zero.
- Added a dedicated `DhikrScreen` and routed the Dhikr tab to it.
- Dhikr screen now supports selected-date navigation, daily progress summary, active counter panel, quick `+1`, `+10`, `-1`, reset, list-level quick increment, and item selection.
- Added Dhikr add/edit bottom sheet with name, optional target count, and category selection from seeded Dhikr categories.
- Added user-facing remove flow for Dhikr items while preserving old logs internally via existing archive behavior.
- Added English and Bangla localization keys for Dhikr labels and regenerated localization classes.
- Added repository tests for Dhikr count increments, session count, target persistence, and negative count clamping.
- Verification completed after Dhikr tracker work: `flutter analyze` passed and `flutter test` passed.
- Fixed a Daily Amal progress hero horizontal overflow caused by the progress title and icon being squeezed beside the percent column on narrow devices.
- Tightened Daily Amal hero layout with ellipsis/wrapping constraints and replaced remaining black-derived visual styling with `ColorScheme` values for better theme consistency.
- Verification completed after Daily Amal overflow/theme fix: `flutter analyze` passed and `flutter test` passed.
- Removed gradients from Prayer cards/background/header badge and aligned Prayer surfaces with the Amal screen's flat `surface`/`surfaceMuted` + token border style.
- Softened Prayer selected controls to use token-tinted surfaces instead of heavy filled states, improving consistency across all themes.
- Verification completed after Prayer theme consistency fix: `flutter analyze` passed and `flutter test` passed.
- Tightened Daily Amal colors so the screen uses only its Amal accent plus neutral `ColorScheme` values; pending items no longer pull in a separate warning accent.
- Adjusted the Black Gold theme feature tokens so Prayer, Amal, Dhikr, Dua, success, and secondary accents stay in the black/gold/neutral family instead of introducing cyan/blue.
- Added a Prayer fard `Pending` option so accidental fard selections can be unmarked and reset to not-applicable punctuality/jamaat states.
- Added repository test coverage for unmarking fard after accidental selection.
- Verification completed after theme consistency/unmark fix: `flutter analyze` passed and `flutter test` passed.
- Removed gradients and cross-feature accent usage from the Dhikr screen so it now uses only the Dhikr token plus neutral `ColorScheme` surfaces, borders, and shadows.
- Verification completed after Dhikr theme consistency fix: `flutter analyze` passed and `flutter test` passed.
- Added local Dua library schema with `dua_categories`, `dua_entries`, and `dua_user_states`, plus a Drift migration from schema v1 to v2.
- Seeded the first curated offline Quranic dua set with Arabic text, transliteration, English meaning, Bangla meaning, source references, and benefit notes.
- Added `DuaRepository` for watching seeded categories/entries and saving user favorite/personal-note state with sync-ready metadata.
- Built and routed the real Dua tab with search, category/favorite filters, source pills, detail sheets, favorite toggles, and personal notes.
- Kept Dua screen theme-consistent: no gradients, raw colors, transparent styling, or cross-feature accent tokens; it uses only the Dua token plus neutral `ColorScheme` values.
- Added English and Bangla localization keys for the Dua library and regenerated localization classes.
- Added tests for Dua seed content and favorite/note repository behavior.
- Verification completed after Dua library work: `flutter analyze` passed and `flutter test` passed.
- Added Reading tracker repository support for watching daily reading logs and saving reading progress with type, unit, source/reference, duration, and note metadata.
- Built and routed a real Reading tab with date navigation, progress summary, create/edit/remove reading plans, and per-day progress logging.
- Reading screen uses the library/Dua accent plus neutral `ColorScheme` values only; no gradients, raw colors, transparent styling, or cross-feature accent tokens were introduced.
- Added English and Bangla localization keys for Reading and regenerated localization classes.
- Added repository test coverage for reading progress saving, negative value clamping, and blank note cleanup.
- Verification completed after Reading tracker work: `flutter analyze` passed and `flutter test` passed.
- Added private Reflection/Gunah repository support for watching daily logs and saving mercy-focused status, resistance count, private note, and local-first privacy metadata.
- Built and routed a real Reflection tab with date navigation, progress summary, create/edit/remove reflection items, and per-day private reflection logging.
- Reflection UI avoids shame wording and uses only the reflection/warning accent plus neutral `ColorScheme` values; no gradients, raw colors, transparent styling, or cross-feature accent tokens were introduced.
- Added English and Bangla localization keys for Reflection and regenerated localization classes.
- Added repository test coverage for reflection status saving, resistance count clamping, private default, and sync-ready state.
- Verification completed after Reflection tracker work: `flutter analyze` passed and `flutter test` passed.
- Local reminder foundation is implemented with a sync-ready `reminder_rules` table, fixed-time schedule type, optional weekday repetition, target type/id links, tone metadata, and Drift schema v3 migration.
- Added `ReminderRepository` with save/update/disable flows for fixed-time reminders and tracker item `reminderEnabled` flag synchronization.
- Added Android local notification foundation using `flutter_local_notifications`, `timezone`, and `flutter_timezone`; app startup initializes notification/timezone services without prompting, and scheduling requests notification permission only when saving a reminder.
- Added Android manifest receivers for scheduled notifications, boot rescheduling support, desugaring config, and disabled Kotlin incremental compilation to avoid cross-drive cache errors from the timezone plugin on this Windows workspace.
- Wired Daily Amal item menus to a reminder sheet with time picker, every-day/weekday chips, save, and remove reminder actions; saved reminders schedule local notifications and show a reminder icon on checklist rows.
- Added English and Bangla localization keys for the reminder UI and regenerated localization classes.
- Added reminder repository tests covering save, update-without-duplicate, disable, tracker item flag clearing, and invalid time rejection.
- Verification completed after reminder foundation work: `flutter analyze` passed, `flutter test` passed, and `flutter build apk --debug` produced `build\app\outputs\flutter-apk\app-debug.apk`.
- Extracted a reusable reminder sheet so fixed-time reminder UX is consistent across feature screens.
- Extended reminder controls to Dhikr, Reading, Reflection, and Dua with the same time picker, every-day/weekday chips, save/remove actions, local notification scheduling, and active reminder indicators.
- Kept reminder UI theme-consistent by passing each section's semantic accent token into the shared reminder sheet and using neutral `ColorScheme` surfaces.
- Verification completed after cross-screen reminder work: `flutter analyze` passed, `flutter test` passed, and `flutter build apk --debug` produced `build\app\outputs\flutter-apk\app-debug.apk`.
