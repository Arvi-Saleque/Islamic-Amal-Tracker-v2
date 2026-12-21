import '../../../core/utils/app_number_formatter.dart';
import '../../dua/utils/dua_search_helper.dart';
import 'quran_meaning_search.dart';
import 'quran_models.dart';
import 'surah_names.dart';

/// A search among the user's own saved ayahs (screens 06 and 08): the
/// surah's name (Bangla or English), its number ("2:255"), an Arabic word
/// (marks and alef forms ignored) or words of the meaning shown.
class QuranSavedQuery {
  QuranSavedQuery(String query)
    : _raw = AppNumberFormatter.normalizeDigits(query.trim()).toLowerCase(),
      _arabic = _loose(DuaSearchHelper.normalizeArabic(query.trim())),
      _words = QuranMeaningSearch.queryWords(query);

  final String _raw;
  final String _arabic;
  final List<String> _words;

  static final _hasArabic = RegExp('[\u0600-\u06FF]');

  bool get isEmpty => _raw.isEmpty;

  /// True when [ref] (with its [arabic] text and [meaning]) matches.
  bool matches(QuranRef ref, {String? arabic, String? meaning}) {
    if (isEmpty) return true;
    if (_hasArabic.hasMatch(_raw)) {
      return arabic != null &&
          _arabic.isNotEmpty &&
          _loose(DuaSearchHelper.normalizeArabic(arabic)).contains(_arabic);
    }
    if (_raw == '${ref.surah}:${ref.ayah}' || _raw == '${ref.surah}') {
      return true;
    }
    if (surahNameBn(ref.surah).toLowerCase().contains(_raw) ||
        surahNameEn(ref.surah).toLowerCase().contains(_raw)) {
      return true;
    }
    if (meaning == null || _words.isEmpty) return false;
    final text = QuranMeaningSearch.normalize(meaning);
    return _words.every(text.contains);
  }

  /// Alef and ta marbuta written alike (as the Quran search does).
  static String _loose(String normalized) =>
      normalized.replaceAll('ا', '').replaceAll('ة', 'ه');
}
