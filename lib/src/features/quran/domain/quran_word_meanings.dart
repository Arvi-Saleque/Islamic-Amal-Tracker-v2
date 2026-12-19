/// One word of an ayah as the reader shows it: the Arabic (with a pause
/// mark that follows it) and its Bangla meaning, if the source has one.
class QuranAyahWord {
  const QuranAyahWord({required this.arabic, this.meaning});

  final String arabic;
  final String? meaning;
}

/// Whether [token] is one of the mushaf's pause marks (ۖ ۗ ۚ …) or the
/// sajda sign, which Tanzil writes as a word of its own.
bool isQuranPauseMark(String token) {
  if (token.length != 1) return false;
  final c = token.codeUnitAt(0);
  return c >= 0x06D6 && c <= 0x06ED;
}

/// The words of an ayah's [body] (the text without its bismillah), each
/// with the meaning at its place in [meanings]. Pause marks stay with the
/// word before them and take no meaning.
List<QuranAyahWord> quranAyahWords(String body, List<String?>? meanings) {
  final words = <QuranAyahWord>[];
  var i = 0;
  for (final token in body.split(' ')) {
    if (token.isEmpty) continue;
    if (isQuranPauseMark(token) && words.isNotEmpty) {
      final last = words.removeLast();
      words.add(
        QuranAyahWord(arabic: '${last.arabic} $token', meaning: last.meaning),
      );
      continue;
    }
    final meaning = meanings != null && i < meanings.length
        ? meanings[i]
        : null;
    words.add(QuranAyahWord(arabic: token, meaning: meaning));
    i++;
  }
  return words;
}

/// QUL's Bangla word-by-word meanings: for every ayah, a meaning for each
/// word of Tanzil's text (null where the source has none).
class QuranWordMeanings {
  const QuranWordMeanings(this.ayahs);

  final List<List<String?>> ayahs;

  List<String?> at(int index) => ayahs[index];
}
