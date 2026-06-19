import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/models/dua_search_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/utils/dua_search_helper.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

void main() {
  group('DuaSearchHelper Tests', () {
    test('Arabic normalization handles diacritics and Persian variants', () {
      // Diacritics
      expect(DuaSearchHelper.normalizeArabic('اللَّهُمَّ'), 'اللهم');
      expect(DuaSearchHelper.normalizeArabic('ٱللَّهُمَّ'), 'اللهم');

      // Persian variants
      expect(DuaSearchHelper.normalizeArabic('ی'), 'ي');
      expect(DuaSearchHelper.normalizeArabic('ک'), 'ك');
      expect(DuaSearchHelper.normalizeArabic('أإآٱ'), 'اااا');
    });

    test('Reference normalization handles Bangla and English digits', () {
      expect(DuaSearchHelper.normalizeReference('১:১৫'), '1:15');
      expect(DuaSearchHelper.normalizeReference('1:15'), '1:15');
    });

    test('Alias expansion strictly matches word boundaries', () {
      // 'rin' should expand to 'debt', 'ঋণ', 'ধার'
      final rinTerms = DuaSearchHelper.getSearchTermsForQuery('rin');
      expect(rinTerms, containsAll(['rin', 'debt', 'ঋণ', 'ধার']));

      // 'rin,' (with punctuation) should still expand
      final rinCommaTerms = DuaSearchHelper.getSearchTermsForQuery('rin,');
      expect(rinCommaTerms, containsAll(['rin,', 'debt', 'ঋণ', 'ধার']));

      // 'string' contains 'rin' but should NOT expand
      final stringTerms = DuaSearchHelper.getSearchTermsForQuery('string');
      expect(stringTerms, isNot(contains('debt')));
    });

    test('Meaning scope is strictly limited to meaning fields', () {
      final entry = DuaEntry(
        id: '1',
        categoryId: 'cat',
        sortOrder: 1,
        title: 'Title',
        arabicText: 'عربي',
        transliteration: 'Qaza',
        englishMeaning: 'Meaning',
        banglaMeaning: 'অর্থ',
        sourceReference: '',
        benefitNote: '',
        isDefault: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final document = DuaSearchDocument(
        entry: entry,
        titleBn: 'শিরোনাম',
        titleEn: 'Title',
        meaningBn: 'অর্থ',
        meaningEn: 'Meaning',
        transliterationBn: 'কাযা',
        transliterationEn: 'Qaza',
        arabicIndopak: 'عربي',
        arabicUthmani: 'عربي',
        noteBn: '',
        noteEn: '',
        referenceBn: '',
        referenceEn: '',
        categoryNameBn: '',
        categoryNameEn: '',
      );

      // Search for 'কাযা' in Meaning scope should fail
      final meaningMatch = DuaSearchHelper.searchDua(
        document: document,
        query: 'কাযা',
        scope: DuaSearchScope.meaning,
      );
      expect(meaningMatch.isMatch, isFalse);

      // Search for 'কাযা' in Smart scope should succeed
      final smartMatch = DuaSearchHelper.searchDua(
        document: document,
        query: 'কাযা',
        scope: DuaSearchScope.smart,
      );
      expect(smartMatch.isMatch, isTrue);
      expect(smartMatch.matchedFields, contains(DuaMatchField.transliteration));
    });

    test('Smart scope automatically switches to Arabic or Reference mode', () {
      final entry = DuaEntry(
        id: '1',
        categoryId: 'cat',
        sortOrder: 1,
        title: 'Title',
        arabicText: 'اللَّهُمَّ',
        transliteration: '',
        englishMeaning: '',
        banglaMeaning: '',
        sourceReference: '1:15',
        benefitNote: '',
        isDefault: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final document = DuaSearchDocument(
        entry: entry,
        titleBn: '',
        titleEn: '',
        meaningBn: '',
        meaningEn: '',
        transliterationBn: '',
        transliterationEn: '',
        arabicIndopak: 'اللَّهُمَّ',
        arabicUthmani: 'اللَّهُمَّ',
        noteBn: '',
        noteEn: '',
        referenceBn: '১:১৫',
        referenceEn: '1:15',
        categoryNameBn: '',
        categoryNameEn: '',
      );

      // Arabic query
      final arabicMatch = DuaSearchHelper.searchDua(
        document: document,
        query: 'اللهم',
        scope: DuaSearchScope.smart,
      );
      expect(arabicMatch.isMatch, isTrue);
      expect(arabicMatch.matchedFields, contains(DuaMatchField.arabic));

      // Reference query
      final refMatch = DuaSearchHelper.searchDua(
        document: document,
        query: '1:15',
        scope: DuaSearchScope.smart,
      );
      expect(refMatch.isMatch, isTrue);
      expect(refMatch.matchedFields, contains(DuaMatchField.reference));
    });

    test('Sorting logic: Title > Meaning > Arabic > Transliteration', () {
      final entry = DuaEntry(
        id: '1',
        categoryId: 'cat',
        sortOrder: 1,
        title: 'test_title',
        arabicText: 'test_arabic',
        transliteration: 'test_translit',
        englishMeaning: 'test_meaning',
        banglaMeaning: 'test_meaning',
        sourceReference: '1:1',
        benefitNote: 'test_note',
        isDefault: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final document = DuaSearchDocument(
        entry: entry,
        titleBn: 'test_title',
        titleEn: 'test_title',
        meaningBn: 'test_meaning',
        meaningEn: 'test_meaning',
        transliterationBn: 'test_translit',
        transliterationEn: 'test_translit',
        arabicIndopak: 'test_arabic', // Just for test
        arabicUthmani: 'test_arabic',
        noteBn: 'test_note',
        noteEn: 'test_note',
        referenceBn: '1:1',
        referenceEn: '1:1',
        categoryNameBn: 'test_cat_bn',
        categoryNameEn: 'test_cat_en',
      );

      final titleMatch = DuaSearchHelper.searchDua(
        document: document,
        query: 'test_title',
      );
      final meaningMatch = DuaSearchHelper.searchDua(
        document: document,
        query: 'test_meaning',
      );
      final arabicMatch = DuaSearchHelper.searchDua(
        document: document,
        query: 'test_arabic',
      );
      final translitMatch = DuaSearchHelper.searchDua(
        document: document,
        query: 'test_translit',
      );
      final noteMatch = DuaSearchHelper.searchDua(
        document: document,
        query: 'test_note',
      );

      expect(titleMatch.score, greaterThan(meaningMatch.score));
      expect(meaningMatch.score, greaterThan(arabicMatch.score));
      expect(arabicMatch.score, greaterThan(translitMatch.score));
      expect(translitMatch.score, greaterThan(noteMatch.score));
    });

    test('Test C: Bilingual category search matches both languages', () {
      final entry = DuaEntry(
        id: '1',
        categoryId: 'cat',
        sortOrder: 1,
        title: 'Title',
        arabicText: 'Ar',
        transliteration: 'Tr',
        englishMeaning: 'En',
        banglaMeaning: 'Bn',
        sourceReference: '',
        benefitNote: '',
        isDefault: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final document = DuaSearchDocument.fromEntry(
        entry,
        categoryNameEn: 'Forgiveness',
        categoryNameBn: 'ক্ষমা',
      );

      final matchEn = DuaSearchHelper.searchDua(
        document: document,
        query: 'forgiveness',
      );
      final matchBn = DuaSearchHelper.searchDua(
        document: document,
        query: 'ক্ষমা',
      );

      expect(matchEn.isMatch, isTrue);
      expect(matchEn.matchedFields, contains(DuaMatchField.category));

      expect(matchBn.isMatch, isTrue);
      expect(matchBn.matchedFields, contains(DuaMatchField.category));
    });

    test(
      'Test D: Dynamic fallback extraction works correctly in DuaSearchDocument',
      () {
        final entryWithMetadata = DuaEntry(
          id: '1',
          categoryId: 'cat',
          sortOrder: 1,
          title: 'Fallback Title',
          arabicText: 'Ar',
          englishMeaning: 'Fallback Meaning En',
          banglaMeaning: '',
          sourceReference: '',
          isDefault: true,
          metadataJson:
              '{"heading_bn": "মেটা বাংলা", "meaning_bn": "মেটা অর্থ"}',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        final document = DuaSearchDocument.fromEntry(
          entryWithMetadata,
          categoryNameEn: 'En Cat',
          categoryNameBn: 'Bn Cat',
        );

        expect(
          document.titleBn,
          'মেটা বাংলা',
        ); // Should pick from metadata over DB title
        expect(
          document.meaningBn,
          'মেটা অর্থ',
        ); // Should pick from metadata over DB banglaMeaning
        expect(
          document.titleEn,
          'Fallback Title',
        ); // No metadata 'heading_en', picks DB title
      },
    );

    test(
      'Test E: Exact match sorts above alias match using production comparator',
      () {
        // Entry A - direct meaning match
        final entryA = DuaEntry(
          id: '1',
          categoryId: 'cat',
          sortOrder: 2,
          title: 'unrelated title',
          arabicText: 'Ar',
          englishMeaning: 'rin',
          banglaMeaning: '',
          sourceReference: '',
          isDefault: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        final docA = DuaSearchDocument.fromEntry(entryA, categoryNameEn: 'Cat');

        // Entry B - alias-only title match
        final entryB = DuaEntry(
          id: '2',
          categoryId: 'cat',
          sortOrder: 1,
          title: 'debt',
          arabicText: 'Ar',
          englishMeaning: 'unrelated meaning',
          banglaMeaning: '',
          sourceReference: '',
          isDefault: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        final docB = DuaSearchDocument.fromEntry(entryB, categoryNameEn: 'Cat');

        final matchA = DuaSearchHelper.searchDua(document: docA, query: 'rin');
        final matchB = DuaSearchHelper.searchDua(document: docB, query: 'rin');

        expect(matchA.hasPrimaryMatch, isTrue);
        expect(matchB.hasPrimaryMatch, isFalse);

        // Despite entryB having a better base score because Title > Meaning,
        // and entryB having a better sortOrder (1 vs 2),
        // the production comparator MUST rank entryA first because hasPrimaryMatch == true.
        final sortResult = DuaSearchHelper.compareSearchMatches(
          a: entryA,
          matchA: matchA,
          b: entryB,
          matchB: matchB,
        );

        // Negative means a (entryA) comes before b (entryB)
        expect(sortResult, lessThan(0));
      },
    );
  });
}
