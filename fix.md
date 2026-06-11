# Localization Fix Skills & Strategies

This document details the exact strategies and "fix skills" used to comprehensively localize the Islamic Amal Tracker v2 UI (specifically the Reflection, Reading, and Reminders features) into Bengali.

## 1. Hardcoded String Extraction & Scripting
Instead of manually hunting and replacing strings which can lead to missed commas or broken syntax, we used custom Dart scripts to automatically identify and extract hidden English text directly into `app_en.arb` and `app_bn.arb`.
*   **Skill used:** Regex-based file parsing and JSON encoding using Dart scripts (`fix_reminders_all.dart`, `fix_reflection_l10n.dart`).
*   **Action taken:** Extracted strings like `"One-tap presets for common islamic habits."`, `"Basic Setup"`, `"Recite Surah Waqiah after Maghrib"`, and injected them securely into the localization maps.
*   **Verification:** Ran `flutter gen-l10n` after every script execution to safely generate the `AppLocalizations` classes.

## 2. Dynamic Memory/Reference Fixing (Dropdown Crashes)
In the Reflection UI, a common error (`There should be exactly one item with [DropdownButton]'s value`) occurred because `items` and `value` were fetching distinct Map instances from `_getMoodPresets(l10n)` on every rebuild.
*   **Skill used:** Flutter Object Equality and State Caching.
*   **Action taken:** Cached the dynamically generated localized lists (e.g., `final moodPresetsList = _getMoodPresets(l10n);`) at the start of the `build` method.
*   **Result:** The dropdowns now refer to the *exact same memory instance* for both the `value` and the `items` array, completely fixing the Red Screen of Death without altering core saving logic.

## 3. Formatting Time and Digits (The Number Localization Pattern)
Flutter's default `TimeOfDay.format(context)` often leaks English digits (e.g., "10:30 AM") even when the locale is set to Bengali, unless the Material Localization is perfectly overridden.
*   **Skill used:** AST-based code replacement and Custom Number Wrapping.
*   **Action taken:** 
    *   Systematically replaced `TimeOfDay(hour: h, minute: m).format(context)` with `AppTimeFormatter.formatTimeOfDay(TimeOfDay(...), l10n.localeName)`.
    *   Found all `.toString()` calculations for offset minutes (e.g., "30 mins before") and strictly wrapped them in `AppTimeFormatter.localizeDigits(offset.toString(), l10n.localeName)`.
*   **Result:** Absolute guarantee that numbers convert to Bengali digits (e.g., `৩০`) seamlessly without breaking the database timestamp storage logic.

## 4. Scope-Aware Variable Injection
When localizing large layout files (like `reminders_screen.dart`), the `AppLocalizations` variable (`l10n`) must be strictly accessible in the correct method scopes.
*   **Skill used:** Lexical scoping analysis.
*   **Action taken:** Passed `AppLocalizations.of(context)` down to extracted builder methods like `_buildSetupTab` and `_buildManageTab` to prevent `Undefined name 'l10n'` errors during compilation.

## 5. Strict Typography Enforcement
Bengali fonts (like Hind Siliguri) often render poorly or with inconsistent clipping if the font weight is completely normal.
*   **Skill used:** Global regex replacements for specific attributes.
*   **Action taken:** Replaced generic font styling with explicit `fontWeight: FontWeight.w700` definitions across feature cards to ensure the Bengali UI remains thick, highly legible, and premium-looking without visual artifacts.
