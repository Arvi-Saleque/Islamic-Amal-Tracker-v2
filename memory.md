# Project Memory

This file must be updated after every implementation session.

## Custom Agent Instructions

**Git Commit & Push Workflow:**
After completing each instruction or even small logical portions of work, all changes MUST be:
1. Staged (`git add .`)
2. Committed with a proper, descriptive commit message.
3. Pushed to the remote repository.

**File Zipping Workflow for Code Review:**
After completing *any* code edit (even if it's just a 1-line change), the following workflow must be executed automatically:
1. Navigate to the base directory: `D:\work\app development\`
2. If a folder named `gpt` exists, forcefully delete it.
3. Create a new `gpt` folder in that directory.
4. Copy all the files that were edited or created during the task into the `gpt` folder.
5. Create a compressed zip archive of the `gpt` folder named `gpt.zip` in `D:\work\app development\`.

This ensures the user can easily send the `gpt.zip` file to their partner for code review after every change.

Example PowerShell script to execute:
```powershell
Remove-Item -Recurse -Force "D:\work\app development\gpt" -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path "D:\work\app development\gpt"
# Copy all modified files here:
# Copy-Item "D:\work\app development\IAM v2\..." -Destination "D:\work\app development\gpt\"
Compress-Archive -Path "D:\work\app development\gpt" -DestinationPath "D:\work\app development\gpt.zip" -Force
```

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
- Daily Amal screen has been visually redesigned: shared premium header with subtitle and tune menu (presets + manage categories), pill-style category chips with icons, token-based progress card, timeline-style item list (connector line + circular check + icon avatar + status pill), and a shared pill add button. All visuals use theme tokens and `ColorScheme` so they adapt across the 10 themes.
- Dua library, Reading tracker, and private Reflection/Gunah tracker are implemented with local repositories, localized UI, and tests.
- Local reminders are implemented across Daily Amal, Dhikr, Reading, Reflection, and Dua with one shared reminder UI and theme-consistent section accents.
- Reports screen is implemented with offline daily section progress, week/month consistency summaries, and mercy-based comeback streak metrics.
- Kaza Manager is implemented with a KazaTrackers table (pending count, completed count, daily target per prayer) and KazaLogs table (daily makeup completions). Database bumped to schema v4 with migration. KazaRepository supports ensureKazaTrackersExist, watchKazaTrackers, watchKazaLogsForDate, setPendingCount, setDailyTarget, incrementKaza, decrementKaza, and computeDaysEstimate. KazaScreen provides a full-screen pushed page with summary card, date navigation, per-prayer pending/target editing, +/- daily makeup controls, progress estimate, and encouragement card. The Prayer progress card now has a Kaza Manager link. 13 Kaza repository tests added. Verification: flutter analyze clean, all 43 tests pass.
- Jumuah support is implemented. Settings has a persistent "Use Jumuah on Fridays" toggle backed by an `app_settings` table (schema v5). When enabled, Friday Dhuhr logs become Jumuah logs with 2 rakat and dedicated status options: Jumuah with congregation, Dhuhr prayed instead, missed, excused, and pending. Prayer dashboard, Today preview, and Reports now count Jumuah correctly. Verification: `flutter analyze` clean and all 48 tests pass.
- Dua-to-Daily-Amal routine linking is implemented. Dua cards and detail sheets can add a dua to the Daily Amal checklist, linked through `TrackerItem.metadataJson` with source metadata so duplicates are prevented without a schema migration. Linked dua items use the Daily Amal "Dua" category, keep the dua meaning as the item description, and remain normal checkbox amal items. Verification: `flutter analyze` clean and all 50 tests pass.
- Prayer time calculation/settings are implemented. Settings can save manual latitude/longitude or use device current location, choose the AlAdhan calculation rule, Asr madhab, and high-latitude rule. Today and Prayer screens show live fetched prayer times from AlAdhan for the selected location/date. Android internet and location permissions are configured. Verification: `flutter analyze`, `flutter test`, and `flutter build apk --debug` pass.
- Presentation structure refactor is implemented. `premium_widgets.dart` is now a barrel export and the shared premium widget kit is split into categorized folders for layout, headers, cards, navigation, buttons, inputs, chips, indicators, and feedback. Large feature presentation files for Daily Amal, Prayer, Dhikr, Reading, Dua, and Reflection are now small screen composition files with providers, widgets, and sheets split under `presentation/providers`, `presentation/widgets`, and `presentation/sheets`. This was structural only: no routes, schema, localization keys, themes, or feature behavior were intentionally changed. Verification: `dart format .`, `flutter analyze`, `flutter test`, and `flutter build apk --debug` pass.
- Premium UI overhaul (2026-05-16): bottom navigation reworked from cramped 9-tab `NavigationBar` into a floating premium pill bar with 4 primary tabs (Today, Prayer, Amal, Dhikr) + a "More" tile that opens a polished `DraggableScrollableSheet` grid for Reading/Dua/Reflection/Reports/Settings. Five weaker themes were completely re-palettized for premium Islamic feel: Ramadan Ember (midnight plum + warm gold/amber), Emerald Ember (Madinah emerald + champagne gold), Deep Teal Night (royal teal + silver moonlight), Manuscript Sepia (parchment cream + sepia/olive/cinnamon, now light), Lantern Gold (ink black + warm gold + copper + cream). Mosque Aqua background lightened for better contrast. `AppTheme.fromPreset` extended with full premium ThemeData: refined `textTheme` (display/headline/title/body/label scales with proper weights and tracking), refined `AppBarTheme`, larger card radii (16), themed `dialogTheme`, `bottomSheetTheme`, floating `snackBarTheme`, themed `inputDecorationTheme`, themed `filled/outlined/text` button themes, themed `chipTheme` and `listTileTheme`, themed `dividerTheme`. Localization keys added (`more`, `moreSections`, `moreSectionsSubtitle`, `close`) in EN + BN. Verification: flutter analyze clean, all 43 tests pass.
- Strict shared design-system refactor (2026-05-16): `AppThemeTokens` is now a full semantic token layer for layout, surfaces, text, accents, navigation, states, progress, and section accents. All 10 themes are manually harmonized palettes, with section colors limited to small accents instead of whole-page identities. Added a complete `premium_widgets.dart` shared widget kit and migrated the main app shell, Today, Settings/foundation page, Prayer, Kaza, Amal, Dhikr, Reading, Dua, Reflection, Reports, and reminder sheet toward shared headers, cards, progress bars, buttons/chips, bottom sheet, empty/loading/error states, and nav styling. Screen-specific gradients and `Colors.*` usage were removed from feature UI. Verification: `dart format lib`, `flutter analyze`, `flutter test`, and `flutter run -d adb-d956811b-gQuMRa._adb-tls-connect._tcp --no-resident` all completed successfully.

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

Implement prayer-relative reminder upgrades next, using the saved prayer time settings and fetched daily wakt times.

## Work Log

### 2026-05-17

- Completed structural presentation refactor for long-term maintainability. Kept main route entry files (`daily_amal_screen.dart`, `prayer_screen.dart`, `dhikr_screen.dart`, `reading_screen.dart`, `reflection_screen.dart`, and `dua_screen.dart`) while moving their local providers, dashboard/widgets, and sheets into subfolders.
- Re-split `lib/src/shared/widgets/premium_widgets.dart` into the final categorized shared widget layout: `layout/`, `headers/`, `cards/`, `navigation/`, `buttons/`, `inputs/`, `chips/`, `indicators/`, and `feedback/`. The root `premium_widgets.dart` remains a barrel export, so existing imports continue to work.
- Used Dart part files for the feature screen splits to preserve private helper behavior during the structural-only refactor and avoid changing widget APIs or routes.
- Verification completed after the refactor: `dart format .`, `flutter analyze`, `flutter test`, and `flutter build apk --debug` all passed. Current test count: 52.
- Implemented prayer time calculation/settings. Added prayer time models for calculation methods, Asr madhab, high-latitude rules, saved coordinates, and fetched daily prayer times.
- Extended `PrayerSettingsRepository` to persist prayer time settings in the existing `app_settings` table without a schema migration.
- Added `PrayerLocationService` using `geolocator` for Android current-location permission flow and coordinates. Added Android `INTERNET`, `ACCESS_COARSE_LOCATION`, and `ACCESS_FINE_LOCATION` permissions.
- Added `PrayerTimeService` that calls AlAdhan's coordinate timings endpoint with date, latitude/longitude, calculation method, school, and high-latitude adjustment, then parses Fajr, Sunrise, Dhuhr, Asr, Maghrib, and Isha.
- Added a Settings prayer-time panel with manual location fields, current-location button, calculation rule dropdown, Asr rule dropdown, high-latitude rule dropdown, and save action.
- Added reusable `PrayerTimesCard` and surfaced it on Today and Prayer screens. If no location is configured, it shows a theme-consistent setup prompt instead of failing.
- Added English and Bangla localization keys for prayer time settings, location errors, and prayer time display. Added tests for settings persistence and AlAdhan response parsing.
- Verification completed after prayer time work: `flutter gen-l10n`, `dart format lib test`, `flutter analyze`, `flutter test`, and `flutter build apk --debug` all passed. Current test count: 52.
- Implemented the first Routine Builder slice: "Add dua to Daily Amal." Added `TrackerRepository.addDuaToDailyAmal`, which creates a Daily Amal checkbox item from a `DuaEntry`, stores source metadata in `TrackerItem.metadataJson`, reuses or creates the Daily Amal "Dua" category, and returns whether a new item was created.
- Added duplicate protection for linked duas by checking active Daily Amal items for `metadataJson` with `source: dua` and the matching `duaId`.
- Added action buttons on Dua cards and the Dua detail sheet for adding the dua to Daily Amal, with localized success/already-added snackbars.
- Daily Amal item cards now show item descriptions, so linked duas display the dua meaning beneath the checklist title.
- Added English and Bangla localization keys for the add-to-Daily-Amal action and snackbars, regenerated localization classes, and added repository tests for linked dua creation and duplicate prevention.
- Verification completed after dua-to-Daily-Amal work: `flutter gen-l10n`, `dart format lib test`, `flutter analyze`, and `flutter test` all passed. Current test count: 50.
- Implemented Jumuah support end to end. Added a persistent `AppSettings` Drift table and schema v5 migration, plus `PrayerSettingsRepository` and `jumuahTrackingEnabledProvider`.
- Updated prayer log bootstrapping so Friday Dhuhr becomes a Jumuah log when the setting is enabled, and switches safely between normal Dhuhr and Jumuah mode if the setting changes.
- Added Jumuah-specific Prayer screen UI: Jumuah title/subtitle, status pills for congregation, Dhuhr prayed instead, missed, excused, and pending, plus note support.
- Wired the Jumuah setting into Today, Prayer, and Reports bootstraps. Reports and Prayer progress now count completed Jumuah correctly, and Jumuah with congregation contributes to the congregation metric.
- Added English and Bangla localization keys for Jumuah settings and controls, regenerated localization classes, and added repository/report tests for Jumuah creation, switching, status updates, and report counting.
- Verification completed after Jumuah work: `dart run build_runner build --delete-conflicting-outputs`, `flutter gen-l10n`, `dart format lib test`, `flutter analyze`, and `flutter test` all passed. Current test count: 48.
- Completed final strict theme safety pass in `lib/src/core/theme/app_theme.dart`: `ColorScheme.light` and `ColorScheme.dark` now explicitly set palette-derived values for primary/secondary/tertiary containers, surface containers, inverse colors, outline/shadow/scrim, error containers, `surfaceTint`, `surfaceDim`, `surfaceBright`, `surfaceVariant`, and `onSurfaceVariant`. This prevents hidden default Material fallback colors from leaking through widgets such as `onSurfaceVariant` text.
- Expanded `AppThemeTokens` with missing semantic design-system fields: `sectionGap`, `itemGap`, `iconBadgeSize`, `bottomSheetBackground`, and `cardShadow`; wired them from every theme palette through the central token factory.
- Expanded `premium_widgets.dart` with the remaining named reusable visual components: `PremiumListCard`, `PremiumCounterCard`, `PremiumActionCard`, `PremiumStatCard`, and `PremiumSettingTile`. `PremiumScreenHeader` now supports compact mode, and `PremiumBottomSheet` now uses the bottom-sheet token.
- Migrated major feature screens to `PremiumPageScaffold` and shared headers: Dua, Prayer, Kaza, Reports, Daily Amal, Dhikr, Reading, and Reflection. Removed local header wrapper classes and remaining local progress-card/helper wrappers where they were only styling duplication.
- Replaced remaining feature-screen `Card(...)` usage and duplicated category/filter/action card styling with shared premium widgets. Date switchers in Reading, Dhikr, and Reflection now use `PremiumDateSwitcher`.
- Verified strict feature-screen style cleanup searches: no remaining matches in `lib/src/features` for raw `Color(0x...)`, `Colors.*`, `LinearGradient`, `RadialGradient`, `BoxDecoration`, `_panelDecoration`, local `_RoundBadge`, `_SquareIconButton`, `_MetricChip`, local `_*Header`, local `_*ProgressCard`, local `_DuaFilterChip`, `_CategoryPill`, `_AddAmalPillButton`, or direct `Card(...)`.
- Verification completed: `dart format lib` passed, `flutter analyze` passed, and `flutter build apk --debug` produced `build\app\outputs\flutter-apk\app-debug.apk`. `flutter build windows --debug` was not applicable because the repo has no Windows desktop project configured.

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
- Added a Reports tab and screen with daily overall progress, Prayer/Amal/Dhikr/Reading/Reflection section metrics, weekly active-day consistency, monthly active-day consistency, and comeback/best streak cards.
- Added `ReportsRepository` to compute reports from existing offline SQLite logs without adding schema or sync complexity.
- Reports use mercy-focused wording and theme tokens only: success, prayer, amal, dhikr, dua, and warning accents are used by section, with neutral `ColorScheme` surfaces.
- Added English and Bangla localization keys for reports and regenerated localization classes.
- Added repository tests for daily section progress, active days, best stretch, and current comeback streak.
- Verification completed after reports/streaks foundation: `flutter analyze` passed, `flutter test` passed, and `flutter build apk --debug` produced `build\app\outputs\flutter-apk\app-debug.apk`.
