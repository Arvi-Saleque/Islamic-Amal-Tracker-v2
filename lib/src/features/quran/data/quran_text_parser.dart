import '../domain/quran_models.dart';

/// Tanzil's text file, "Text (with aya numbers)": one ayah per line as
/// `surah|ayah|text`, then the copyright notice in lines that start with
/// `#`. The file is kept exactly as downloaded (Tanzil's terms).
class TanzilText {
  const TanzilText({
    required this.refs,
    required this.ayahs,
    required this.notice,
  });

  final List<QuranRef> refs;
  final List<String> ayahs;

  /// The `#` lines, without the `#` and one space.
  final String notice;
}

TanzilText parseTanzilText(String raw) {
  final refs = <QuranRef>[];
  final ayahs = <String>[];
  final notice = <String>[];
  var lineNo = 0;
  for (var line in raw.split('\n')) {
    lineNo++;
    if (line.endsWith('\r')) line = line.substring(0, line.length - 1);
    if (lineNo == 1 && line.startsWith('\uFEFF')) line = line.substring(1);
    if (line.trim().isEmpty) continue;
    if (line.startsWith('#')) {
      var text = line.substring(1);
      if (text.startsWith(' ')) text = text.substring(1);
      notice.add(text);
      continue;
    }
    final first = line.indexOf('|');
    final second = first < 0 ? -1 : line.indexOf('|', first + 1);
    final surah = first < 0 ? null : int.tryParse(line.substring(0, first));
    final ayah = second < 0
        ? null
        : int.tryParse(line.substring(first + 1, second));
    if (surah == null || ayah == null) {
      throw FormatException('Quran text: bad line $lineNo');
    }
    refs.add(QuranRef(surah, ayah));
    ayahs.add(line.substring(second + 1));
  }
  return TanzilText(refs: refs, ayahs: ayahs, notice: notice.join('\n').trim());
}

/// Checks the parsed text against the metadata: every surah's ayahs in
/// order (1..n), nothing missing or extra. Throws [FormatException].
void checkTanzilTextOrder(TanzilText text, QuranMetadata metadata) {
  if (text.refs.length != metadata.ayahTotal) {
    throw FormatException(
      'Quran text has ${text.refs.length} ayahs, expected ${metadata.ayahTotal}',
    );
  }
  var i = 0;
  for (final surah in metadata.surahs) {
    for (var a = 1; a <= surah.ayahCount; a++, i++) {
      final ref = text.refs[i];
      if (ref.surah != surah.number || ref.ayah != a) {
        throw FormatException(
          'Quran text: expected ${surah.number}:$a, got $ref',
        );
      }
    }
  }
}
