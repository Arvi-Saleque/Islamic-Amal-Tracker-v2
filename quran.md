# Quranic Dua System

This document explains how the Quranic Dua book should work, how the UI reads dua data, and what JSON format is needed when adding a specific Quranic dua.

## Goal

The Quranic Dua book is not a simple dua list. It is a focused Quranic supplication library where users can browse, filter, study, search, and open each dua in a detailed card.

The intended flow is:

```text
Book page -> Quranic filters/index -> Dua list -> Dua detail card
```

The system must support a large future dataset, not just a few seeded duas. Every dua should carry enough metadata for UI display, Bangla/English localization, search, Surah/Ayah filtering, category filtering, and future advanced filters.

## Current UI Behavior

When the user opens the Quranic Duas book, the page shows:

1. Book header
2. Search field
3. Quranic filter panel
4. Contents/index
5. Expandable dua groups
6. Dua rows
7. Dua detail sheet/card

The Quranic filter panel has:

- Content style dropdown
- Surah dropdown
- Ayah range fields
- Category dropdown
- Reset button
- Result count

## Content Style

The content style dropdown controls how the index is grouped.

### By Category

Groups duas by their Quranic dua category.

Examples:

- Acceptance of Deeds
- Forgiveness
- Protection
- Parents
- Marriage
- Knowledge
- Danger

### By Surah Order

Groups duas by Surah name in Quran order.

Examples:

- Al-Baqarah
- Ali 'Imran
- Al-A'raf
- Taha
- Al-Anbiya
- At-Tahrim

Surah labels should show Surah names, not only Surah numbers.

## Advanced Filtering

Filters combine together. The final result is the intersection of all selected filters.

Example:

```text
Surah: Al-Baqarah
Ayah range: 100-200
Category: Danger
Search: "rabbana"
```

This should show only duas that:

- Belong to Surah Al-Baqarah
- Overlap ayahs 100-200
- Match category Danger
- Match the search query

## Surah Filter

The Surah dropdown is generated from existing dua metadata.

If a dua has:

```json
"surah_no": 2,
"surah_name_en": "Al-Baqarah"
```

then Al-Baqarah appears in the dropdown.

If older data only has a source reference like:

```json
"sourceReference": "Quran 2:201"
```

the system can still parse Surah number and Ayah number as a fallback.

For best future behavior, always provide full Surah metadata in the JSON.

## Ayah Range Filter

Ayah fields are enabled only after selecting a Surah.

By default, selecting a Surah means:

```text
Show all duas from that Surah.
```

If the user enters an ayah range, the system shows duas whose ayah range overlaps the selected range.

Example dua:

```json
"ayah_start": 127,
"ayah_end": 127
```

Selected filter:

```text
Surah: Al-Baqarah
Ayah from: 100
Ayah to: 200
```

This dua appears because ayah 127 is inside 100-200.

For duas that span multiple ayahs, use:

```json
"ayah_start": 286,
"ayah_end": 286
```

or:

```json
"ayah_start": 83,
"ayah_end": 86
```

## Category Filter

Each dua should have a main category. The category is used for grouping and filtering.

Example:

```json
"category": "Acceptance of Deeds",
"category_bn": "আমল কবুল"
```

The category should be human-readable, not only an internal ID. The system creates a filter key internally from this label.

## Search System

The search system should use all important fields, including:

- Heading
- Arabic text
- Transliteration
- Meaning
- Surah name
- Reference
- Category
- Filter tags
- Bangla search tags
- Banglish search tags
- English search tags
- Notes
- Context
- Metadata JSON

This is why every dua should include rich search tags. Users may search in:

- English
- Bangla
- Banglish
- Arabic
- Partial transliteration
- Topic words

Example Banglish tags:

```json
"search_tags_banglish": [
  "amal",
  "kobul",
  "qobul",
  "rabbana taqabbal"
]
```

## Localization

The Dua UI supports Bangla and English.

If the selected locale is Bangla, the UI should use:

- `heading_bn`
- `short_meaning_bn`
- `meaning_bn`
- `transliteration_bn`
- `surah_name_bn`
- `category_bn`
- `ayah_context_bn`
- `note_bn`
- `when_to_read_bn`
- `benefit_summary_bn`

If the selected locale is English, the UI should use:

- `heading_en`
- `short_meaning_en`
- `meaning_en`
- `transliteration_en`
- `surah_name_en`
- `category`
- `ayah_context_en`
- `note_en`

Arabic text remains Arabic in both locales.

## Dua Detail Card

When a user taps a dua row, the detail card should show:

- Localized heading
- Arabic text
- Transliteration
- Localized meaning
- Source/reference
- Context if available
- Note/benefit if available
- Favorite action
- Reminder action
- Add to daily amal action
- Copy Arabic action

## Required JSON Format

When you want to add a Quranic dua, send one JSON object per dua using this format.

Required fields are marked with `required`.

```json
{
  "id": "quranic_dua_baqarah_002_127_acceptance_of_deeds",

  "book_id": "quranic_dua",
  "index_id": "para_01_duas",

  "heading_bn": "আমল কবুলের দোয়া",
  "heading_en": "Dua for Acceptance of Deeds",
  "short_meaning_bn": "আল্লাহর কাছে আমল কবুলের দোয়া",
  "short_meaning_en": "A dua asking Allah to accept our deeds",

  "arabic": "رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنْتَ السَّمِيعُ الْعَلِيمُ",
  "arabic_uthmani": "رَبَّنَا تَقَبَّلْ مِنَّآ ۖ إِنَّكَ أَنتَ ٱلسَّمِيعُ ٱلْعَلِيمُ",
  "arabic_normalized": "ربنا تقبل منا انك انت السميع العليم",

  "transliteration_bn": "রব্বানা তাকাব্বাল মিন্না, ইন্নাকা আনতাস সামীউল আলীম",
  "transliteration_en": "Rabbana taqabbal minna, innaka Antas-Samee‘ul-‘Aleem",

  "meaning_bn": "হে আমাদের রব, আমাদের পক্ষ থেকে কবুল করুন। নিশ্চয়ই আপনি সর্বশ্রোতা, সর্বজ্ঞ।",
  "meaning_en": "Our Lord, accept this from us. Indeed, You are the All-Hearing, the All-Knowing.",

  "reference_text": "সূরা আল-বাকারা ২:১২৭",
  "reference_text_en": "Surah Al-Baqarah 2:127",
  "surah_no": 2,
  "surah_name_bn": "আল-বাকারা",
  "surah_name_en": "Al-Baqarah",
  "surah_name_ar": "البقرة",
  "ayah_start": 127,
  "ayah_end": 127,
  "juz_no": 1,

  "source_scope": "partial_ayah",
  "is_full_ayah": false,
  "ayah_context_bn": "ইবরাহিম (আ.) ও ইসমাঈল (আ.) যখন কাবার ভিত্তি নির্মাণ করছিলেন, তখন তাঁরা এই দোয়া করেছিলেন।",
  "ayah_context_en": "Ibrahim and Ismail made this dua while raising the foundations of the House.",

  "category": "Acceptance of Deeds",
  "category_bn": "আমল কবুল",
  "dua_type": "direct_dua",
  "filter_tags": [
    "Daily",
    "Ibadah",
    "Short",
    "After Good Deed"
  ],

  "search_tags_bn": [
    "আমল",
    "ইবাদত",
    "কবুল",
    "কবুলের দোয়া",
    "নেক আমল",
    "ইবরাহিম",
    "ইসমাঈল",
    "কাবা"
  ],
  "search_tags_banglish": [
    "amal",
    "ibadat",
    "kobul",
    "qobul",
    "amal kobul",
    "rabbana taqabbal",
    "taqabbal minna",
    "ibrahim",
    "ismail",
    "kaaba"
  ],
  "search_tags_en": [
    "acceptance",
    "accepted deeds",
    "good deeds",
    "worship",
    "ibadah",
    "Ibrahim",
    "Ismail",
    "Kaaba"
  ],

  "note_bn": "যেকোনো ভালো আমল, ইবাদত, দান, নামাজ, কুরআন তিলাওয়াত বা দ্বীনি কাজের পর এই দোয়া পড়া অর্থবহ।",
  "note_en": "This dua is meaningful after any act of worship or good deed, asking Allah to accept it.",
  "when_to_read_bn": "ভালো আমল বা ইবাদতের পর পড়া যায়।",
  "when_to_read_en": "Can be read after worship or any good deed.",
  "benefit_summary_bn": "আল্লাহর কাছে নিজের আমল কবুল হওয়ার জন্য বিনয়ের সাথে দোয়া করা।",
  "benefit_summary_en": "A humble dua asking Allah to accept one's deeds.",

  "length_type": "short",
  "difficulty_level": "easy",
  "memorization_priority": "high",

  "audio_url": null,
  "reciter_name": null,
  "word_by_word_json": null,

  "arabic_source": "Quran.com / Uthmani Quran text",
  "translation_source": "Meaning adapted from Quran.com English meaning",
  "transliteration_source": "Manual Bangla transliteration",
  "source_url": "https://quran.com/en/al-baqarah/127",

  "review_status": "needs_scholar_review",
  "reviewed_by": null,
  "reviewed_at": null,

  "display_order": 10,
  "is_featured": true,
  "is_active": true,

  "created_at": "2026-06-08T00:00:00Z",
  "updated_at": "2026-06-08T00:00:00Z",
  "version": 1
}
```

## Minimum Fields I Need From You

For a dua to work properly in the Quranic Dua system, send at least:

```json
{
  "id": "unique_stable_id",
  "book_id": "quranic_dua",
  "heading_bn": "",
  "heading_en": "",
  "arabic": "",
  "arabic_uthmani": "",
  "arabic_normalized": "",
  "transliteration_bn": "",
  "transliteration_en": "",
  "meaning_bn": "",
  "meaning_en": "",
  "reference_text": "",
  "reference_text_en": "",
  "surah_no": 0,
  "surah_name_bn": "",
  "surah_name_en": "",
  "surah_name_ar": "",
  "ayah_start": 0,
  "ayah_end": 0,
  "juz_no": 0,
  "source_scope": "partial_ayah",
  "is_full_ayah": false,
  "category": "",
  "category_bn": "",
  "filter_tags": [],
  "search_tags_bn": [],
  "search_tags_banglish": [],
  "search_tags_en": [],
  "display_order": 0,
  "is_active": true
}
```

## Field Meaning

### Identity

- `id`: Stable unique ID. Do not change after release.
- `book_id`: Should be `quranic_dua`.
- `index_id`: Optional grouping key for future structure, such as `para_01_duas`, `surah_002_duas`, or `topic_acceptance`.

### Display

- `heading_bn`: Bangla title.
- `heading_en`: English title.
- `short_meaning_bn`: Short Bangla summary for list/card UI.
- `short_meaning_en`: Short English summary for list/card UI.

### Arabic

- `arabic`: Clean Arabic text.
- `arabic_uthmani`: Uthmani Quran script.
- `arabic_normalized`: Arabic without harakat/special marks for search.

### Transliteration

- `transliteration_bn`: Bangla pronunciation.
- `transliteration_en`: Roman transliteration.

### Meaning

- `meaning_bn`: Bangla meaning.
- `meaning_en`: English meaning.

### Quran Reference

- `reference_text`: Bangla reference.
- `reference_text_en`: English reference.
- `surah_no`: Quran Surah number.
- `surah_name_bn`: Bangla Surah name.
- `surah_name_en`: English Surah name.
- `surah_name_ar`: Arabic Surah name.
- `ayah_start`: Starting ayah number.
- `ayah_end`: Ending ayah number.
- `juz_no`: Juz/Para number.

### Source Scope

Use `source_scope` to explain how much of the ayah is used.

Allowed values:

- `full_ayah`
- `partial_ayah`
- `multi_ayah`

Use `is_full_ayah` as a boolean:

- `true`: the full ayah is included.
- `false`: only the dua portion is included.

### Category and Tags

- `category`: Main English category.
- `category_bn`: Main Bangla category.
- `dua_type`: Type of dua, such as `direct_dua`, `prophetic_quranic_dua`, `praise_then_dua`.
- `filter_tags`: General future filter tags.
- `search_tags_bn`: Bangla searchable keywords.
- `search_tags_banglish`: Banglish/romanized searchable keywords.
- `search_tags_en`: English searchable keywords.

### Context and Notes

- `ayah_context_bn`: Bangla background/context.
- `ayah_context_en`: English background/context.
- `note_bn`: Bangla note.
- `note_en`: English note.
- `when_to_read_bn`: Bangla usage suggestion.
- `when_to_read_en`: English usage suggestion.
- `benefit_summary_bn`: Bangla benefit summary.
- `benefit_summary_en`: English benefit summary.

### Learning Filters

- `length_type`: `short`, `medium`, or `long`.
- `difficulty_level`: `easy`, `medium`, or `hard`.
- `memorization_priority`: `high`, `medium`, or `low`.

### Audio and Future Data

- `audio_url`: Optional recitation URL.
- `reciter_name`: Optional reciter name.
- `word_by_word_json`: Optional word-by-word data for future learning mode.

### Review

- `review_status`: Use `needs_scholar_review` until reviewed.
- `reviewed_by`: Scholar/reviewer name.
- `reviewed_at`: Review timestamp.

### Ordering and State

- `display_order`: Sort order inside lists.
- `is_featured`: Whether to highlight this dua later.
- `is_active`: Whether this dua should appear in the app.
- `version`: Data version.

## Recommended Category Examples

Use consistent category names so filtering stays clean.

Examples:

- Acceptance of Deeds
- Forgiveness
- Protection
- Danger
- Parents
- Marriage
- Children
- Knowledge
- Guidance
- Rizq
- Patience
- Gratitude
- Akhirah
- Jannah
- Jahannam Protection
- Oppression
- Illness
- Travel
- Iman
- Tawbah

## How To Send Me 5 Duas

Send an array of 5 JSON objects:

```json
[
  {
    "id": "quranic_dua_example_1",
    "book_id": "quranic_dua"
  },
  {
    "id": "quranic_dua_example_2",
    "book_id": "quranic_dua"
  }
]
```

Each object should follow the full JSON format above.

If you cannot provide everything, send the minimum required fields first. I can insert those and leave review/audio/word-by-word fields as `null`.

## Automated Workflow for Adding Duas (Agent Process)

To efficiently bulk-insert duas into the application, the following automated workflow is currently being used:

1. **Receive JSON Batch**: The user provides a batch of duas in the defined JSON format.
2. **Save JSON**: The agent saves this batch into a temporary JSON file (e.g., `new_duas_28.json`).
3. **Execute Python Script**: The agent runs `python append_duas_fast.py new_duas_X.json`.
   - This script parses the JSON, dynamically generates sequential unique IDs (e.g., `quranic_dua_000100`), and formats the data into the `_quranicDuaEntryFromMetadataJson(...)` Dart syntax.
   - It automatically locates the `allEntries` list inside `lib/src/core/database/seeds/dua_entry_seed.dart` and safely appends the new entries at the end.
4. **Format Code**: The agent runs `dart format lib/src/core/database/seeds/dua_entry_seed.dart` to ensure the newly appended Dart code is properly formatted and maintains codebase standards.
5. **Confirm & Repeat**: The agent confirms the successful addition to the user and awaits the next batch.

This process guarantees that data entry occurs efficiently and safely in the background, minimizing manual copy-pasting errors.
