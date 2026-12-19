import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/quran_word_meanings.dart';

/// QUL's Bangla word-by-word meanings, lined up with Tanzil's words (see
/// assets/quran/README.md).
const quranWordMeaningsAsset = 'assets/quran/wbw-bn-qul.json';

QuranWordMeanings parseQuranWordMeanings(String raw) {
  final decoded = jsonDecode(raw);
  final rows = decoded is Map ? decoded['ayahs'] : null;
  if (rows is! List || rows.length != 6236) {
    throw const FormatException('word meanings: expected 6236 ayahs');
  }
  return QuranWordMeanings([
    for (final row in rows)
      [for (final m in row as List) m is String ? m : null],
  ]);
}

/// Loaded on first use and kept while the app runs (~2.5 MB).
final quranWordMeaningsProvider = FutureProvider<QuranWordMeanings>((
  ref,
) async {
  ref.keepAlive();
  final raw = await rootBundle.loadString(quranWordMeaningsAsset, cache: false);
  return compute(parseQuranWordMeanings, raw);
});
