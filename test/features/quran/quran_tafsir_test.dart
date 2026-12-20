import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_download.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_tafsir_view.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_translation_view.dart';

const _order = [
  QuranRef(1, 1),
  QuranRef(1, 2),
  QuranRef(1, 3),
  QuranRef(1, 4),
  QuranRef(2, 1),
];

String _qul(Map<String, Object> entries) => jsonEncode(entries);

void main() {
  group('QUL tafsir file', () {
    final info = quranDownloadIbnKathirBn.info;

    test('ayahs explained together share one text and one group', () {
      final t = parseQuranTranslation(
        info,
        _qul({
          '1:1': {'text': '<p>এক</p>'},
          '1:2': {
            'text': '<p>দুই থেকে চার</p>',
            'ayah_keys': ['1:2', '1:3', '1:4'],
          },
          '1:3': '1:2',
          '1:4': '1:2',
          '2:1': {'text': '<p>পাঁচ</p>'},
        }),
        _order,
      );
      expect(t.textAt(0), '<p>এক</p>');
      expect(t.textAt(3), '<p>দুই থেকে চার</p>');
      expect(t.groupAt(0), (first: 0, last: 0));
      expect(t.groupAt(1), (first: 1, last: 3));
      expect(t.groupAt(3), (first: 1, last: 3));
      expect(t.groupAt(4), (first: 4, last: 4));
    });

    test('a missing ayah or a pointer out of its group is refused', () {
      expect(
        () => parseQuranTranslation(
          info,
          _qul({
            '1:1': {'text': 'a'},
            '1:2': {'text': 'b'},
            '1:3': '1:1',
            '1:4': {'text': 'c'},
            '2:1': {'text': 'd'},
          }),
          _order,
        ),
        throwsFormatException,
      );
      expect(
        () => parseQuranTranslation(
          info,
          _qul({
            '1:1': {'text': 'a'},
            '1:2': {'text': 'b'},
            '1:3': {'text': 'c'},
            '1:4': {'text': 'd'},
          }),
          _order,
        ),
        throwsFormatException,
      );
    });
  });

  test('a tafsir is laid out paragraph by paragraph', () {
    expect(quranParagraphs('<p>এক <b>দুই</b></p><p></p><p>তিন</p>'), [
      'এক <b>দুই</b>',
      'তিন',
    ]);
    expect(quranParagraphs('শুধু লেখা'), ['শুধু লেখা']);
  });

  test('Ibn Kathir is listed first, read as a QUL file', () {
    expect(quranDownloads.first, quranDownloadIbnKathirBn);
    expect(quranDownloadIbnKathirBn.sha256, hasLength(64));
  });

  test('Ahsanul Bayaan is a QUL tafsir after Ibn Kathir', () {
    expect(quranDownloads.indexOf(quranDownloadAhsanulBayaanBn), 1);
    expect(quranDownloadAhsanulBayaanBn.sha256, hasLength(64));
  });

  test('Zakaria\'s tafsir is a QUL tafsir before Al-Mukhtasar', () {
    expect(
      quranDownloads.indexOf(quranDownloadZakariaTafsirBn),
      quranDownloads.indexOf(quranDownloadMukhtasarBn) - 1,
    );
    expect(quranDownloadZakariaTafsirBn.sha256, hasLength(64));
  });

  test('em is italic, b is bold, other tags are dropped', () {
    final span = quranRichText('ক <em>(সূরা ২:২)</em> <b>খ</b><u>গ</u>');
    final parts = span.children!.cast<TextSpan>();
    expect(parts.map((p) => p.text).join(), 'ক (সূরা ২:২) খগ');
    expect(
      parts.firstWhere((p) => p.text == '(সূরা ২:২)').style!.fontStyle,
      FontStyle.italic,
    );
    expect(
      parts.firstWhere((p) => p.text == 'খ').style!.fontWeight,
      FontWeight.w700,
    );
  });

  test('Saheeh International is a downloadable Tanzil translation', () {
    expect(quranDownloadTranslations.last, quranDownloadSaheehEn);
    expect(
      quranDownloadSaheehEn.info.format,
      QuranTranslationFormat.tanzilText,
    );
    expect(quranDownloadSaheehEn.languageCode, 'en');
    const prefs = QuranReaderPrefs(translationIds: ['en.sahih', 'bn.bengali']);
    // Bundled ones first, then downloaded ones, in the settings' order.
    expect(prefs.shownTranslationIds, ['bn.bengali', 'en.sahih']);
    expect(
      prefs.withTranslation('en.sahih', shown: false).shownTranslationIds,
      ['bn.bengali'],
    );
  });

  group('four more Bangla translations', () {
    const items = [
      quranDownloadTaisirulQuranBn,
      quranDownloadMujiburRahmanBn,
      quranDownloadRawaiAlBayanBn,
      quranDownloadZohurulHoqueBn,
    ];

    test('are downloadable Bangla translations before Saheeh', () {
      expect(quranDownloadTranslations, [...items, quranDownloadSaheehEn]);
      for (final item in items) {
        expect(item.languageCode, 'bn');
        expect(item.info.format, QuranTranslationFormat.quranEncJson);
        expect(item.sha256, hasLength(64));
        expect(item.path, startsWith('translation/'));
        expect(QuranDownloadItem.byId(item.id), same(item));
      }
      final ids = quranDownloads.map((i) => i.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('read their rows with no footnotes', () {
      final raw = jsonEncode({
        'translation_key': 'bn-taisirul-quran-simple',
        'ayahs': [
          for (final ref in _order) [ref.surah, ref.ayah, 'ক ${ref.ayah}', ''],
        ],
      });
      final t = parseQuranTranslation(
        quranDownloadTaisirulQuranBn.info,
        raw,
        _order,
      );
      expect(t.textAt(4), 'ক 1');
      expect(t.footnoteAt(0), isNull);
    });

    test('are shown after the bundled ones', () {
      const prefs = QuranReaderPrefs(
        translationIds: ['ben_zohurulhoque', 'bengali_zakaria'],
      );
      expect(prefs.shownTranslationIds, [
        'bengali_zakaria',
        'ben_zohurulhoque',
      ]);
    });
  });
}
