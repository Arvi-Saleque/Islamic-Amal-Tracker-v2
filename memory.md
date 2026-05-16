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

## Current Recommended Next Step

Build the local database foundation and dynamic tracker engine using the offline-first definition/log model.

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
