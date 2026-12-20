import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/quran_models.dart';
import '../domain/quran_translation.dart';
import 'quran_download_store.dart';
import 'quran_reader_store.dart';
import 'quran_repository.dart';
import 'quran_text_parser.dart';

/// Parses a translation file (see [QuranTranslationFormat]) and checks
/// that it has every ayah in [order]. Throws [FormatException] otherwise.
QuranTranslation parseQuranTranslation(
  QuranTranslationInfo info,
  String raw,
  List<QuranRef> order,
) {
  final List<QuranRef> refs;
  final List<String> texts;
  List<String>? footnotes;
  List<int>? groupStarts;
  String? fileVersion;
  var notice = '';
  switch (info.format) {
    case QuranTranslationFormat.tanzilText:
      final parsed = parseTanzilText(raw);
      refs = parsed.refs;
      texts = parsed.ayahs;
      notice = parsed.notice;
    case QuranTranslationFormat.quranEncJson:
      final decoded = jsonDecode(raw);
      final rows = decoded is Map ? decoded['ayahs'] : null;
      if (rows is! List) throw FormatException('${info.id}: no ayahs');
      final version = (decoded as Map)['version'];
      if (version is String) fileVersion = version;
      refs = [];
      texts = [];
      footnotes = [];
      for (final row in rows) {
        if (row is! List ||
            row.length < 4 ||
            row[0] is! int ||
            row[1] is! int ||
            row[2] is! String) {
          throw FormatException('${info.id}: bad row ${refs.length + 1}');
        }
        refs.add(QuranRef(row[0] as int, row[1] as int));
        texts.add(row[2] as String);
        footnotes.add(row[3] is String ? row[3] as String : '');
      }
    case QuranTranslationFormat.qulTafsirJson:
      final decoded = jsonDecode(raw);
      if (decoded is! Map) throw FormatException('${info.id}: not a map');
      String key(QuranRef ref) => '${ref.surah}:${ref.ayah}';
      final indexByKey = {
        for (var i = 0; i < order.length; i++) key(order[i]): i,
      };
      refs = order;
      texts = [];
      groupStarts = [];
      for (var i = 0; i < order.length; i++) {
        final entry = decoded[key(order[i])];
        if (entry is Map && entry['text'] is String) {
          texts.add(entry['text'] as String);
          groupStarts.add(i);
          continue;
        }
        // Explained with the ayah before it: the same group, same text.
        final start = entry is String ? indexByKey[entry] : null;
        if (start == null ||
            start >= i ||
            groupStarts[start] != start ||
            groupStarts[i - 1] != start) {
          throw FormatException('${info.id}: bad entry ${order[i]}');
        }
        texts.add(texts[start]);
        groupStarts.add(start);
      }
  }
  if (refs.length != order.length) {
    throw FormatException(
      '${info.id}: ${refs.length} ayahs, expected ${order.length}',
    );
  }
  for (var i = 0; i < order.length; i++) {
    if (refs[i] != order[i]) {
      throw FormatException('${info.id}: expected ${order[i]}, got ${refs[i]}');
    }
  }
  return QuranTranslation(
    info: info,
    texts: texts,
    notice: notice,
    footnotes: footnotes,
    groupStarts: groupStarts,
    fileVersion: fileVersion,
  );
}

QuranTranslation _parseInIsolate(
  ({String id, String raw, List<QuranRef> order}) job,
) => parseQuranTranslation(
  QuranTranslationInfo.byId(job.id)!,
  job.raw,
  job.order,
);

Future<QuranTranslation> loadQuranTranslation(
  AssetBundle bundle,
  QuranTranslationInfo info,
  QuranData data,
) async {
  final raw = await bundle.loadString(info.asset, cache: false);
  final order = [for (var i = 0; i < data.ayahCount; i++) data.refAt(i)];
  return compute(_parseInIsolate, (id: info.id, raw: raw, order: order));
}

/// One translation, loaded once and kept while the app runs (2-14 MB).
final quranTranslationProvider =
    FutureProvider.family<QuranTranslation, String>((ref, id) async {
      ref.keepAlive();
      final info = QuranTranslationInfo.byId(id);
      if (info == null) {
        throw ArgumentError.value(id, 'id', 'not a translation');
      }
      final data = await ref.watch(quranDataProvider.future);
      return loadQuranTranslation(rootBundle, info, data);
    });

/// The translations the reader shows under each ayah, in the order of the
/// settings list. Empty: Arabic only. One that fails to load is left out.
final quranShownTranslationsProvider = Provider<List<QuranTranslation>>((ref) {
  final prefs =
      ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
  final downloads = ref.watch(quranDownloadsProvider).value ?? const {};
  return [
    for (final id in prefs.shownTranslationIds)
      if (QuranTranslationInfo.byId(id) != null)
        ?ref.watch(quranTranslationProvider(id)).value
      else if (downloads[id] is QuranDownloaded)
        ?ref.watch(quranDownloadedTextProvider(id)).value,
  ];
});
