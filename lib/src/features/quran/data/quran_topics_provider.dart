import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../dua/presentation/providers/selected_dua_filter_controller.dart';
import '../domain/quran_topics.dart';

/// The Quranic dua book's ayahs as topics for the Quran search; null
/// while the dua book loads.
final quranTopicAyahsProvider = Provider<List<QuranTopicAyah>?>((ref) {
  final entries = ref.watch(duaEntriesProvider).value;
  return entries == null ? null : quranTopicAyahsFrom(entries);
});
