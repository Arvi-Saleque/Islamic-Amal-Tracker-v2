# Dua Content Addition Guide

This guide explains how to add new Duas to the Islamic Amal Tracker v2 database so that they are fully localized in both Bengali and English.

## 1. DuaEntry Database Schema
When inserting a new `DuaEntry` into the database (e.g., via `dua_entry_seed.dart`), you will need to provide standard fallback fields. However, the app relies heavily on `metadataJson` for dynamic localization.

**Base fields:**
- `id`: A unique string ID (e.g. `quranic_dua_baqarah_002_201`).
- `categoryId`: The ID of the category this dua belongs to (e.g. `dua_category_quranic`).
- `title`: The fallback English title.
- `arabicText`: The fallback Arabic text (preferably Uthmani).
- `transliteration`: The fallback English transliteration.
- `englishMeaning`: The fallback English meaning.
- `banglaMeaning`: The fallback Bangla meaning.
- `sourceReference`: The fallback source reference.
- `benefitNote`: The fallback English benefit note.

## 2. The `metadataJson` Structure (CRUCIAL)
To ensure the Dua displays perfectly in both English and Bangla without any hardcoded code changes, you **must** include the following keys in the `metadataJson` JSON string:

### Localization Keys
* `"heading_bn"`: The title in Bangla (e.g., `"দুনিয়া ও আখিরাতের কল্যাণের দোয়া"`).
* `"heading_en"`: The title in English (e.g., `"Good in this world and the next"`).
* `"meaning_bn"`: The full meaning in Bangla.
* `"meaning_en"`: The full meaning in English.
* `"short_meaning_bn"`: A brief summary of the meaning in Bangla (used in list views).
* `"short_meaning_en"`: A brief summary of the meaning in English.
* `"transliteration_bn"`: The transliteration (উচ্চারণ) in Bangla.
* `"transliteration_en"`: The transliteration in English.
* `"reference_text"`: The source reference in Bangla (e.g., `"সূরা আল-বাকারা ২:২০১"`).
* `"reference_text_en"`: The source reference in English (e.g., `"Surah Al-Baqarah 2:201"`).
* `"note_bn"`: The benefit/note in Bangla.
* `"note_en"`: The benefit/note in English.

### Arabic Script Support
We support both Uthmani and IndoPak scripts. 
* `"arabic_uthmani"`: The Uthmani script version of the Arabic text.
* `"arabic_indopak"`: (Optional but Highly Recommended) The IndoPak/Easy Bangla script version of the Arabic text.

*Note: If a user selects IndoPak font settings but `"arabic_indopak"` is missing, the app will gracefully fall back to the Uthmani text.*

### Search & Tags (Optional but helpful)
* `"search_tags_bn"`: Array of Bengali search keywords.
* `"search_tags_banglish"`: Array of Banglish search keywords (e.g., `["rabbana", "dunya", "akhirat"]`).
* `"search_tags_en"`: Array of English search keywords.

## 3. Adding New Categories
If you are introducing a completely new category in `dua_category_seed.dart` (e.g. `dua_category_new`):
1. Add it to the seed file.
2. **Important:** Open `lib/src/features/dua/utils/dua_l10n_helper.dart`.
3. Locate the `categoryNameById` function.
4. Add your new category ID to the `switch` statement with both English and Bangla names:
   ```dart
   case 'dua_category_new':
     return isBn ? 'নতুন ক্যাটাগরি' : 'New Category';
   ```

## Example `metadataJson` Payload:
```json
{
  "heading_bn": "হিদায়াতের দোয়া",
  "heading_en": "Dua for Guidance",
  "short_meaning_bn": "সরল পথে চলার দোয়া",
  "short_meaning_en": "A dua for being guided to the straight path",
  "arabic_uthmani": "اهْدِنَا الصِّرَٰطَ الْمُسْتَقِيمَ",
  "arabic_indopak": "اِہۡدِنَا الصِّرَاطَ الۡمُسۡتَقِیۡمَ",
  "transliteration_bn": "ইহদিনাসসিরা-তাল মুছতাকীম",
  "transliteration_en": "Ihdinas-siratal-mustaqeem",
  "meaning_bn": "আমাদের সরল পথে পরিচালিত কর।",
  "meaning_en": "Guide us along the Straight Path.",
  "reference_text": "সূরা আল-ফাতিহা ১:৬",
  "reference_text_en": "Surah Al-Fatihah 1:6",
  "note_bn": "এটি কুরআনের সবচেয়ে নিয়মিত পঠিত হিদায়াতের দোয়া।",
  "note_en": "This is one of the most frequently recited Quranic duas for guidance."
}
```
