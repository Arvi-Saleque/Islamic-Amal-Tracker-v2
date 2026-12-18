import 'package:flutter/material.dart';

import '../domain/quran_models.dart';
import 'quran_reader_screen.dart';

/// The in-app path of an ayah: `/quran/2/255` (go_router, app_router.dart).
/// Reminders, widgets and dua cards can open the reader with it.
String quranAyahPath(QuranRef ref) => '/quran/${ref.surah}/${ref.ayah}';

/// Opens the reader at [start] over the whole app (the bottom bar hides).
Future<void> openQuranReader(
  BuildContext context,
  QuranRef start, {
  bool highlight = false,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => QuranReaderScreen(start: start, highlight: highlight),
    ),
  );
}

/// Opens the reader on [range] only ("বাকারা ২৫৫-২৫৭").
Future<void> openQuranRange(BuildContext context, QuranRange range) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => QuranReaderScreen(start: range.start, range: range),
    ),
  );
}
