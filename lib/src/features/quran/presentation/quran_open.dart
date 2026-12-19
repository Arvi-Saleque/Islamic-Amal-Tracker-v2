import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../domain/quran_models.dart';
import 'quran_navigation.dart';
import 'quran_page_screen.dart';
import 'quran_story_screen.dart';

/// Opens [start] the way the reader chose in its settings (পড়ার ধরন):
/// ayah by ayah, its mushaf page, or story mode over its surah. Used where
/// a surah or a place is opened from the Quran's home and lists.
Future<void> openQuranAt(
  BuildContext context,
  WidgetRef ref,
  QuranRef start, {
  bool highlight = false,
}) async {
  final prefs =
      ref.read(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
  final data = ref.read(quranDataProvider).value;
  if (data == null || prefs.readingMode == QuranReadingMode.list) {
    await openQuranReader(context, start, highlight: highlight);
    return;
  }
  final at = data.clamp(start);
  switch (prefs.readingMode) {
    case QuranReadingMode.page:
      await openQuranPages(context, data.pageAt(data.indexOf(at)));
    case QuranReadingMode.story:
      await openQuranStory(context, quranSurahRange(data, at.surah), start: at);
    case QuranReadingMode.list:
      break;
  }
}
