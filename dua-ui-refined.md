# Dua UI Refinement Context Reference

This document captures the implementation context for the redesigned book-based Dua library flow and refined floating detail sheet on the `dua-ui` branch. Use this file as a reference for any future extensions or debugging.

---

## 🌿 Branch & Git Status
* **Branch Name**: `dua-ui`
* **Status**: Clean working tree. All layout redesigns, modular widgets, and viewport height fixes have been successfully analyzed, tested, and committed to git history.

---

## 📂 Codebase Inventory

### 1. Created Reusable Widgets
Located in `lib/src/features/dua/presentation/widgets/`:
* **[dua_library_header.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_library_header.dart)**: Header card for the main Dua Library screen. Features an Islamic cover art background decoration.
* **[dua_book_card.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_book_card.dart)**: Individual book spine visualization card with progress badges.
* **[dua_book_grid.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_book_grid.dart)**: Grid list holding book cards responsive to mobile viewports.
* **[dua_book_index_header.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_book_index_header.dart)**: Premium card at the top of the Index list highlighting total book stats.
* **[dua_index_expandable_section.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_index_expandable_section.dart)**: Expandable group container (`ExpansionTile`) representing a chapter group.
* **[dua_index_dua_row.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_index_dua_row.dart)**: Individual supplication clickable list row showing indicators like recommended counts and bookmarks.
* **[dua_detail_header.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_detail_header.dart)**: Bottom-sheet header showing title, category badge, bookmark, and reminder actions.
* **[dua_arabic_card.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_arabic_card.dart)**: The central sanctuary card rendering the scripture with copy actions, dynamic Tasbih Counter tap triggers, and success animation.
* **[dua_meaning_section.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_meaning_section.dart)**: Unified, localized cards showing translation texts.
* **[dua_transliteration_section.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_transliteration_section.dart)**: Styled wrapper for phonetic pronunciations.
* **[dua_source_section.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_source_section.dart)**: Reference section wrapper.
* **[dua_note_card.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_note_card.dart)**: Virtues/notes container showing benefit alerts.
* **[dua_detail_action_bar.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_detail_action_bar.dart)**: Consistent horizontal and vertical button grid for favorites, reminders, and daily routine hooks.
* **[dua_personal_note_field.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/widgets/dua_personal_note_field.dart)**: Styled textarea showing character/saving status for writing personal notes.

### 2. Modified Core Files
* **[dua_screen.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/dua_screen.dart)**: Re-routed main page body to show `DuaBookGrid` and updated scaffold wrappers to prevent scrolling layout exceptions.
* **[dua_book_index_screen.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/dua_book_index_screen.dart)**: Renders the lists of expandable chapters and implements search query matching.
* **[dua_detail_sheet.dart](file:///d:/Effy%20tech/Islamic-Amal-Tracker-v2/lib/src/features/dua/presentation/sheets/dua_detail_sheet.dart)**: Simplified file body by delegating components to their dedicated reusable sub-widgets. Uses dynamic accent colors.

---

## 🛠 Architectural Notes

### Dynamic Color Coordination
Accent colors for the headers and actions are resolved dynamically using `getDuaAccentColor` based on the virtual collection/book the Dua belongs to:
* Morning/Evening $\rightarrow$ `tokens.warning` (Gold/Amber)
* Shaykh Ahmadullah $\rightarrow$ `tokens.primaryAccent` (Gold/Sand)
* Protection $\rightarrow$ `tokens.successColor` (Green)
* Forgiveness $\rightarrow$ `tokens.warning` (Amber)
* Quranic $\rightarrow$ `tokens.dua` (Teal)
* Hisnul Muslim $\rightarrow$ `tokens.primaryAccent` (Gold/Sand)
* Life Moments $\rightarrow$ `tokens.dhikr` (Blue/Indigo)
* Other Authors $\rightarrow$ `tokens.mutedAccent` (Muted Bronze)

### Viewport Height Fix
The main `DuaScreen` layout was corrected to use a native `Scaffold` + `SafeArea` + `RefreshIndicator` containing `CustomScrollView` directly. Previously, `PremiumPageScaffold` forced an outer `SingleChildScrollView` wrapper which threw a runtime vertical viewport layout crash when containing a nested `CustomScrollView`.

---

## 🧪 Verification Commands
Ensure these commands continue to pass before merging the code:
* **Static Analysis**: `flutter analyze`
* **Unit/Widget Tests**: `flutter test` (all 695 tests must pass)

---

## 📋 Manual Verification Checklist
* [ ] Tap the "Dua" tab in the bottom bar $\rightarrow$ main book collections grid appears.
* [ ] Tap on "Quranic Duas" book $\rightarrow$ table of contents index screen opens showing category chapters.
* [ ] Search within the book index $\rightarrow$ filters group headings and entries in real-time.
* [ ] Tap a category tile $\rightarrow$ expands with list rows displaying Duas compiled inside it.
* [ ] Tap a Dua list item $\rightarrow$ floating sheet slides up cleanly.
* [ ] Toggle bookmark/reminder $\rightarrow$ syncs state instantly across sheet and list row.
* [ ] Tap fingerprint/counter orb $\rightarrow$ increments Tasbih counter and triggers completion ripple.
