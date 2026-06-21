import '../../../core/database/app_database.dart';
import '../utils/dua_l10n_helper.dart';

/// Represents the fields that can be matched during a search.
enum DuaMatchField {
  title,
  meaning,
  arabic,
  transliteration,
  reference,
  note,
  category,
}

/// A structured representation of a DuaEntry with extracted metadata
/// and localized text fields. Used to guarantee search logic searches
/// exactly the same content that the UI renders.
class DuaSearchDocument {
  final DuaEntry entry;
  final String? bookId;
  final String titleBn;
  final String titleEn;
  final String meaningBn;
  final String meaningEn;
  final String transliterationBn;
  final String transliterationEn;
  final String arabicUthmani;
  final String arabicIndopak;
  final String referenceBn;
  final String referenceEn;
  final String noteBn;
  final String noteEn;
  final String categoryNameBn;
  final String categoryNameEn;

  DuaSearchDocument({
    required this.entry,
    this.bookId,
    required this.titleBn,
    required this.titleEn,
    required this.meaningBn,
    required this.meaningEn,
    required this.transliterationBn,
    required this.transliterationEn,
    required this.arabicUthmani,
    required this.arabicIndopak,
    required this.referenceBn,
    required this.referenceEn,
    required this.noteBn,
    required this.noteEn,
    required this.categoryNameBn,
    required this.categoryNameEn,
  });

  /// Factory to cleanly extract all fields, independent of UI context
  factory DuaSearchDocument.fromEntry(
    DuaEntry entry, {
    required String categoryNameEn,
    String? categoryNameBn,
  }) {
    final metadata = DuaL10nHelper.metadataOf(entry);
    final bookId = metadata['book_id'] as String?;

    String fallbackString(String? metadataVal, String? dbVal) {
      if (metadataVal != null && metadataVal.isNotEmpty) return metadataVal;
      if (dbVal != null && dbVal.isNotEmpty) return dbVal;
      return '';
    }

    String joinSearchValues(List<Object?> values) {
      return values
          .whereType<String>()
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toSet()
          .join('\n\n');
    }

    return DuaSearchDocument(
      entry: entry,
      bookId: bookId,
      titleBn: fallbackString(metadata['heading_bn']?.toString(), entry.title),
      titleEn: fallbackString(metadata['heading_en']?.toString(), entry.title),
      meaningBn: fallbackString(
        metadata['meaning_bn']?.toString(),
        entry.banglaMeaning,
      ),
      meaningEn: fallbackString(
        metadata['meaning_en']?.toString(),
        entry.englishMeaning,
      ),
      transliterationBn: fallbackString(
        metadata['transliteration_bn']?.toString(),
        entry.transliteration,
      ),
      transliterationEn: fallbackString(
        metadata['transliteration_en']?.toString(),
        entry.transliteration,
      ),
      arabicUthmani: fallbackString(
        metadata['arabic_uthmani']?.toString(),
        entry.arabicText,
      ),
      arabicIndopak: fallbackString(
        metadata['arabic_indopak']?.toString(),
        entry.arabicText,
      ),
      referenceBn: fallbackString(
        metadata['reference_text']?.toString(),
        entry.sourceReference,
      ),
      referenceEn: fallbackString(
        metadata['reference_text_en']?.toString(),
        entry.sourceReference,
      ),
      categoryNameEn: joinSearchValues([
        categoryNameEn,
        metadata['category']?.toString(),
      ]),
      categoryNameBn: joinSearchValues([
        categoryNameBn,
        metadata['category_bn']?.toString(),
      ]),
      noteBn: joinSearchValues([
        metadata['note_bn'],
        metadata['when_to_read_bn'],
        metadata['benefit_summary_bn'],
        entry.benefitNote,
      ]),
      noteEn: joinSearchValues([
        metadata['note_en'],
        metadata['when_to_read_en'],
        metadata['benefit_summary_en'],
        entry.benefitNote,
      ]),
    );
  }
}

/// Returned by the search engine, encapsulating match details and rankings.
class DuaSearchMatch {
  final bool isMatch;
  final Set<DuaMatchField> matchedFields;
  final Map<DuaMatchField, String> matchedTexts;
  final double score;
  final DuaMatchField? primaryField;
  final bool hasPrimaryMatch;

  DuaSearchMatch({
    required this.isMatch,
    this.matchedFields = const {},
    this.matchedTexts = const {},
    this.score = 0.0,
    this.primaryField,
    this.hasPrimaryMatch = false,
  });

  factory DuaSearchMatch.noMatch() =>
      DuaSearchMatch(isMatch: false, hasPrimaryMatch: false);
}
