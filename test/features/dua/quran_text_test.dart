import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart'
    show Builder, DefaultWidgetsLocalizations, Locale, Localizations, SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/presentation/widgets/quran_arabic_text.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/utils/dua_l10n_helper.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/utils/dua_search_helper.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/utils/quranic_dua_filter_helper.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

// Start of each juz (surah, ayah), standard Hafs division.
const _juzStarts = [
  (1, 1),
  (2, 142),
  (2, 253),
  (3, 93),
  (4, 24),
  (4, 148),
  (5, 82),
  (6, 111),
  (7, 88),
  (8, 41),
  (9, 93),
  (11, 6),
  (12, 53),
  (15, 1),
  (17, 1),
  (18, 75),
  (21, 1),
  (23, 1),
  (25, 21),
  (27, 56),
  (29, 46),
  (33, 31),
  (36, 28),
  (39, 32),
  (41, 47),
  (46, 1),
  (51, 31),
  (58, 1),
  (67, 1),
  (78, 1),
];

int _juzOf(int surah, int ayah) {
  var juz = 1;
  for (var i = 0; i < _juzStarts.length; i++) {
    final (s, a) = _juzStarts[i];
    if (surah > s || (surah == s && ayah >= a)) juz = i + 1;
  }
  return juz;
}

DuaEntry _entry(String id, Map<String, Object?> metadata) => DuaEntry(
  id: id,
  categoryId: 'dua_category_quranic',
  title: id,
  arabicText: 'رَبَّنَا',
  englishMeaning: 'meaning',
  sourceReference: 'Surah Test 1:1',
  metadataJson: jsonEncode(metadata),
  sortOrder: 1,
  isDefault: true,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  late AppDatabase database;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await database.seedInitialData();
  });

  tearDown(() => database.close());

  Future<List<DuaEntry>> quranicEntries() async {
    final entries = await database.select(database.duaEntries).get();
    return entries
        .where((e) => DuaL10nHelper.metadataOf(e)['book_id'] == 'quranic_dua')
        .toList();
  }

  group('Quranic seed text', () {
    test(
      'Arabic is clean, from Tanzil, and the metadata keys are readable',
      () async {
        final entries = await quranicEntries();
        expect(entries, hasLength(737));
        final foreign = RegExp('[ঀ-৿A-Za-z԰-֏�]');
        final bangla = RegExp('[ঀ-৿]');
        for (final entry in entries) {
          final m = DuaL10nHelper.metadataOf(entry);
          final uthmani = m['arabic_uthmani'] as String;
          expect(foreign.hasMatch(uthmani), isFalse, reason: entry.id);
          expect(entry.arabicText, uthmani, reason: entry.id);
          expect(m['arabic_source'], contains('Tanzil'), reason: entry.id);
          expect(
            m.keys.where(bangla.hasMatch),
            isEmpty,
            reason: '${entry.id} has a Bangla metadata key',
          );
          expect(m['kind'], anyOf('dua', 'message'), reason: entry.id);
          final surah = m['surah_no'] as int;
          final start = m['ayah_start'] as int;
          expect(m['ayah_end'] as int, greaterThanOrEqualTo(start));
          expect(m['juz_no'], _juzOf(surah, start), reason: entry.id);
          final indopak = m['arabic_indopak'] as String? ?? '';
          expect(foreign.hasMatch(indopak), isFalse, reason: entry.id);
          expect(
            entry.englishMeaning.contains('আল্লাহ'),
            isFalse,
            reason: entry.id,
          );
        }
      },
    );

    test('previously broken ayahs now read as in the mushaf', () async {
      final byId = {for (final e in await quranicEntries()) e.id: e};
      String text(String id) =>
          DuaL10nHelper.metadataOf(byId[id]!)['arabic_uthmani'] as String;

      // 4:59 had "المسول" for "الرسول".
      final nisa59 = DuaSearchHelper.normalizeArabic(
        text('quranic_msg_nisa_004_059_obey_allah_messenger'),
      );
      expect(nisa59, contains('الرسول'));
      expect(nisa59, isNot(contains('المسول')));
      // 59:18 repeated "and let every soul look to what it sent ahead".
      expect(
        'وَلْتَنظُرْ'.allMatches(text('quranic_dua_p28_006')),
        hasLength(1),
      );
    });

    test(
      'famous prophetic and rabbana duas are in the Quranic Duas book',
      () async {
        final byId = {for (final e in await quranicEntries()) e.id: e};
        bool inDuaBook(String id) => DuaSearchHelper.matchesVirtualFilter(
          entry: byId[id]!,
          categoryName: 'Quranic Duas',
          virtualFilterId: '__collection_quranic__',
        );
        expect(inDuaBook('quranic_dua_para_16_013'), isTrue); // 20:25–28 Musa
        expect(
          inDuaBook('quranic_dua_alaraf_007_023_wronged_ourselves_forgive_us'),
          isTrue,
        );
        expect(
          inDuaBook('quranic_dua_para_17_006'),
          isTrue,
        ); // 21:89–90 Zakariya
        expect(
          inDuaBook('quranic_msg_baqarah_002_045_patience_prayer'),
          isFalse,
        );
      },
    );

    test(
      'multi-ayah entries keep their whole range for the ayah filter',
      () async {
        final byId = {for (final e in await quranicEntries()) e.id: e};
        final info = QuranicDuaInfo.fromEntry(
          byId['quranic_dua_fatihah_001_006_007_guidance']!,
          fallbackCategoryId: 'x',
          fallbackCategoryName: 'x',
        );
        expect(info.ayahStart, 6);
        expect(info.ayahEnd, 7);
        expect(
          info.matchesSurahRange(
            selectedSurahNo: 1,
            selectedAyahStart: 7,
            selectedAyahEnd: 7,
          ),
          isTrue,
        );
      },
    );
  });

  group('dua content version', () {
    test(
      'existing rows are rewritten once per content version, not every start',
      () async {
        const id = 'dua_rabbana_atina';
        Future<void> setTitle(String title) =>
            (database.update(database.duaEntries)
                  ..where((e) => e.id.equals(id)))
                .write(DuaEntriesCompanion(title: Value(title)));
        Future<String> title() async => (await (database.select(
          database.duaEntries,
        )..where((e) => e.id.equals(id))).getSingle()).title;

        await setTitle('changed');
        await database.seedInitialData();
        expect(await title(), 'changed', reason: 'same version: left alone');

        await (database.delete(
          database.syncMetadata,
        )..where((row) => row.key.equals(duaContentVersionKey))).go();
        await database.seedInitialData();
        expect(
          await title(),
          isNot('changed'),
          reason: 'new version: rewritten',
        );
      },
    );
  });

  group('Arabic fonts', () {
    test('each mode has a font that can show its script', () {
      expect(QuranArabicText.fontFamilyFor(ArabicFontMode.notoNaskh), 'Hafs');
      expect(
        QuranArabicText.fontFamilyFor(ArabicFontMode.noorehuda),
        'QuranIndopak',
      );
      expect(
        QuranArabicText.fontFamilyFor(ArabicFontMode.amiriQuran),
        'AmiriQuran',
      );
      expect(
        QuranArabicText.fontFamilyFor(ArabicFontMode.scheherazade),
        'ScheherazadeNew',
      );
      expect(
        QuranArabicText.fontFamilyFor(ArabicFontMode.noorehudaText),
        'Noorehuda',
      );
      expect(
        QuranArabicText.fontFamilyFor(ArabicFontMode.notoNaskhPlain),
        'NotoNaskhArabic',
      );
      expect(
        QuranArabicText.fontFamilyFor(ArabicFontMode.amiriColored),
        'AmiriQuranColored',
      );
    });

    test(
      'IndoPak mode falls back to the Uthmani font when there is no IndoPak text',
      () {
        const indopakSettings = ArabicFontSettings(
          fontSize: 30,
          scriptMode: ArabicScriptMode.indopak,
          fontMode: ArabicFontMode.noorehuda,
        );
        final withIndopak = _entry('a', {
          'arabic_indopak': 'رَبَّنَا',
          'arabic_uthmani': 'رَبَّنَا',
        });
        final without = _entry('b', {
          'arabic_indopak': '',
          'arabic_uthmani': 'رَبَّنَا',
        });
        expect(
          DuaL10nHelper.entryArabicFontMode(withIndopak, indopakSettings),
          ArabicFontMode.noorehuda,
        );
        // No IndoPak text: the chosen font (a saved legacy "noorehuda" reads
        // as the Noorehuda font).
        expect(
          DuaL10nHelper.entryArabicFontMode(without, indopakSettings),
          ArabicFontMode.noorehudaText,
        );
      },
    );
  });

  group('Arabic search', () {
    test('everyday spelling finds mushaf spelling', () {
      expect(
        DuaSearchHelper.checkMatches('ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ', {
          'العالمين',
        }, isArabic: true),
        isNotNull,
      );
      expect(
        DuaSearchHelper.checkMatches('رَبِّ', {'ا'}, isArabic: true),
        isNull,
        reason: 'a lone alif must not match everything',
      );
    });
  });

  group('topic filter', () {
    String topic(String category) => QuranicDuaInfo.fromEntry(
      _entry('t', {'category': category}),
      fallbackCategoryId: 'x',
      fallbackCategoryName: 'x',
    ).categoryKey;

    test('matches whole words, not pieces of words', () {
      expect(topic('Blessing'), 'mercy'); // not "sin"
      expect(topic('Choosing the Hereafter'), 'hereafter');
      expect(topic('Iman'), 'faith');
      expect(topic('Trust and Taqwa'), 'trust');
      expect(topic('Seeking Forgiveness'), 'forgiveness');
    });
  });

  group('ayah part label', () {
    test('split ayahs are numbered 1..n in the seed', () async {
      final entries = await quranicEntries();
      final groups = <String, List<Map<String, dynamic>>>{};
      var partial = 0;
      for (final entry in entries) {
        final m = DuaL10nHelper.metadataOf(entry);
        if (m['is_full_ayah'] == false) partial++;
        if (m['ayah_part_no'] == null && m['ayah_part_count'] == null) continue;
        expect(m['is_full_ayah'], isFalse, reason: entry.id);
        expect(m['ayah_start'], m['ayah_end'], reason: entry.id);
        groups
            .putIfAbsent('${m['surah_no']}:${m['ayah_start']}', () => [])
            .add(m);
      }
      expect(partial, 187);
      expect(groups, hasLength(13));
      // Nested excerpts (one entry inside the other) are not numbered.
      expect(
        groups.keys,
        isNot(anyOf(contains('7:23'), contains('7:151'), contains('9:4'))),
      );
      for (final MapEntry(:key, :value) in groups.entries) {
        final count = value.first['ayah_part_count'] as int;
        expect(value, hasLength(count), reason: key);
        expect(value.map((m) => m['ayah_part_no']).toSet(), {
          for (var i = 1; i <= count; i++) i,
        }, reason: key);
      }
      expect(groups['9:18'], hasLength(3));
      expect(groups['7:156'], hasLength(3));
    });

    test('label text', () {
      String label(Map<String, dynamic> m, {bool bangla = true}) =>
          DuaL10nHelper.ayahPartLabel(m, bangla: bangla);

      expect(label({'is_full_ayah': true}), '');
      expect(label({}), '', reason: 'non-Quranic entries have no flag');
      expect(label({'is_full_ayah': false}), 'আয়াতের অংশ');
      expect(label({'is_full_ayah': false}, bangla: false), 'Part of an ayah');
      final split = {
        'is_full_ayah': false,
        'ayah_part_no': 2,
        'ayah_part_count': 3,
      };
      expect(label(split), 'অংশ ২/৩');
      expect(label(split, bangla: false), 'Part 2 of 3');
      expect(
        label({'is_full_ayah': false, 'ayah_part_no': 1, 'ayah_part_count': 1}),
        'আয়াতের অংশ',
      );
      expect(
        label({'is_full_ayah': false, 'ayah_part_no': 4, 'ayah_part_count': 3}),
        'আয়াতের অংশ',
      );
    });

    testWidgets('is appended to the reference', (tester) async {
      final split = _entry('s', {
        'is_full_ayah': false,
        'ayah_part_no': 1,
        'ayah_part_count': 3,
      });
      final full = _entry('f', {'is_full_ayah': true});
      late String splitText;
      late String fullText;
      await tester.pumpWidget(
        Localizations(
          locale: const Locale('bn'),
          delegates: const [DefaultWidgetsLocalizations.delegate],
          child: Builder(
            builder: (context) {
              splitText = DuaL10nHelper.withAyahPartLabel(
                context,
                split,
                'সূরা আত-তাওবা ৯:১৮',
              );
              fullText = DuaL10nHelper.withAyahPartLabel(
                context,
                full,
                'সূরা আল-ফাতিহা ১:২',
              );
              return const SizedBox();
            },
          ),
        ),
      );
      expect(splitText, 'সূরা আত-তাওবা ৯:১৮ · অংশ ১/৩');
      expect(fullText, 'সূরা আল-ফাতিহা ১:২');
    });
  });

  group('references', () {
    test('every Quranic entry uses the one surah name list', () async {
      final entries = await quranicEntries();
      final otherDigits = RegExp('[٠-٩۰-۹]');
      for (final entry in entries) {
        final m = DuaL10nHelper.metadataOf(entry);
        final surah = m['surah_no'] as int;
        final start = m['ayah_start'] as int;
        final end = m['ayah_end'] as int;
        final range = start == end ? '$surah:$start' : '$surah:$start-$end';
        final nameBn = QuranicDuaFilterHelper.getSurahNameBn(surah);
        expect(m['surah_name_bn'], nameBn, reason: entry.id);
        expect(
          m['reference_text'],
          'সূরা $nameBn ${AppTimeFormatter.localizeDigits(range, 'bn')}',
          reason: entry.id,
        );
        expect(
          m['reference_text_en'],
          'Surah ${m['surah_name_en']} $range',
          reason: entry.id,
        );
        expect(entry.sourceReference, m['reference_text_en'], reason: entry.id);
        expect(
          otherDigits.hasMatch(m['reference_text'] as String),
          isFalse,
          reason: entry.id,
        );
      }
    });
  });

  group('no transliteration for Quranic text', () {
    DuaEntry make(String id, String categoryId, String source) => DuaEntry(
      id: id,
      categoryId: categoryId,
      title: id,
      arabicText: 'رَبَّنَا',
      transliteration: 'Rabbana',
      englishMeaning: 'meaning',
      sourceReference: source,
      sortOrder: 1,
      isDefault: true,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    test(
      'Quranic books and ayahs in other collections count as Quranic text',
      () async {
        final all = await database.select(database.duaEntries).get();
        final byId = {for (final e in all) e.id: e};
        for (final id in [
          'dua_rabbana_atina',
          'dua_rabbana_zalamna',
          'dua_rabbi_zidni_ilma',
          'dua_la_ilaha_illa_anta',
          'dua_rabbana_la_tuzigh',
          'dua_rabbana_atmim_nurana',
          'dua_ahmadullah_1',
          'dua_ahmadullah_2',
          'dua_ahmadullah_3',
          'masnun_dua_29_ride_animal_vehicle',
          'masnun_dua_30_ride_boat',
          'masnun_dua_31_ride_motor_vehicle',
        ]) {
          expect(DuaL10nHelper.isQuranicText(byId[id]!), isTrue, reason: id);
        }
        for (final id in [
          'masnun_dua_01_sleep',
          'dua_ahmadullah_6',
          'dua_ahmadullah_12',
        ]) {
          expect(DuaL10nHelper.isQuranicText(byId[id]!), isFalse, reason: id);
        }
        final quranic = all.where(DuaL10nHelper.isQuranicText).length;
        expect(quranic, greaterThanOrEqualTo(737));
      },
    );

    testWidgets('entryTransliteration is empty for them in both languages', (
      tester,
    ) async {
      final quranicBook = make(
        'dua_rabbana_atina',
        'dua_category_quranic',
        'Quran 2:201',
      );
      final otherBook = make('x', 'dua_category_ahmadullah', 'Quran 7:23');
      final masnun = make(
        'm',
        'dua_category_masnun_sleep',
        'নূরানী পদ্ধতিতে কুরআন শিক্ষা',
      );
      for (final locale in const [Locale('bn'), Locale('en')]) {
        late List<String> texts;
        await tester.pumpWidget(
          Localizations(
            locale: locale,
            delegates: const [DefaultWidgetsLocalizations.delegate],
            child: Builder(
              builder: (context) {
                texts = [
                  for (final e in [quranicBook, otherBook, masnun])
                    DuaL10nHelper.entryTransliteration(context, e),
                ];
                return const SizedBox();
              },
            ),
          ),
        );
        expect(texts[0], '', reason: '$locale: Bangla override must not leak');
        expect(texts[1], '', reason: '$locale');
        expect(texts[2], 'Rabbana', reason: '$locale');
      }
    });
  });
}
