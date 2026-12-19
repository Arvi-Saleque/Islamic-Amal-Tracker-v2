import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/quran_models.dart';
import '../domain/quran_translation.dart';
import 'quran_reader_store.dart';
import 'quran_repository.dart';
import 'quran_text_parser.dart';

/// Parses a Tanzil translation file ("surah|ayah|text" lines, then its
/// notice) and checks that it has every ayah in [order]. Throws
/// [FormatException] otherwise.
QuranTranslation parseQuranTranslation(
  QuranTranslationInfo info,
  String raw,
  List<QuranRef> order,
) {
  final parsed = parseTanzilText(raw);
  if (parsed.refs.length != order.length) {
    throw FormatException(
      '${info.id}: ${parsed.refs.length} ayahs, expected ${order.length}',
    );
  }
  for (var i = 0; i < order.length; i++) {
    if (parsed.refs[i] != order[i]) {
      throw FormatException(
        '${info.id}: expected ${order[i]}, got ${parsed.refs[i]}',
      );
    }
  }
  return QuranTranslation(
    info: info,
    texts: parsed.ayahs,
    notice: parsed.notice,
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

/// One translation, loaded once and kept while the app runs (~2 MB each).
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
  return [
    for (final id in prefs.shownTranslationIds)
      ?ref.watch(quranTranslationProvider(id)).value,
  ];
});
