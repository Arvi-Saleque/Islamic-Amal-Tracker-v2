import 'quran_models.dart';

/// How an ayah is laid out on screen. The text itself is never changed:
/// [bismillah] + ' ' + [body] is the ayah exactly as stored.
class AyahDisplayParts {
  const AyahDisplayParts({required this.body, this.bismillah});

  /// The bismillah that opens the first ayah of surahs 2-114 (not 9) in
  /// the Tanzil text, shown under the surah's title; null elsewhere.
  final String? bismillah;
  final String body;
}

/// Splits the bismillah off the first ayah of a surah for display.
/// - Surah 1: the bismillah is itself ayah 1, nothing is split.
/// - Surah 9: has no bismillah.
/// - Others: Tanzil writes it at the start of ayah 1
///   (`2|1|بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ الٓمٓ`); in 95 and 97 its
///   ba carries a shadda.
AyahDisplayParts ayahDisplayParts(QuranData data, int index) {
  final text = data.textAt(index);
  final ref = data.refAt(index);
  if (ref.ayah != 1 || ref.surah == 1 || ref.surah == 9) {
    return AyahDisplayParts(body: text);
  }
  final end = _bismillahEnd(text, data.text(const QuranRef(1, 1)));
  if (end != null) {
    return AyahDisplayParts(
      bismillah: text.substring(0, end),
      body: text.substring(end + 1),
    );
  }
  return AyahDisplayParts(body: text);
}

const _shadda = '\u0651';

/// Where [bismillah] ends at the start of [text] (followed by a space),
/// or null. Tanzil writes the ba of 95:1 and 97:1 with a shadda
/// (`بِّسْمِ`), joined in recitation to the end of the surah before, so an
/// extra shadda in [text] is allowed; it stays in the split-off part.
int? _bismillahEnd(String text, String bismillah) {
  var t = 0;
  for (var b = 0; b < bismillah.length; b++, t++) {
    while (t < text.length && text[t] == _shadda && bismillah[b] != _shadda) {
      t++;
    }
    if (t >= text.length || text[t] != bismillah[b]) return null;
  }
  if (t >= text.length || text[t] != ' ') return null;
  return t;
}

/// Whether a surah's title is followed by a bismillah line (all but 1,
/// where it is the first ayah, and 9).
bool surahHasBismillahLine(int surah) => surah != 1 && surah != 9;

const _arabicIndicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

/// [n] in Arabic-Indic digits (٢٥٥), for the ayah-end sign.
String arabicIndicNumber(int n) =>
    n.toString().split('').map((d) => _arabicIndicDigits[int.parse(d)]).join();

/// Hizb number (1-60) and quarter (0 = start, 1 = ¼, 2 = ½, 3 = ¾) of hizb
/// quarter [quarter] (1-240).
({int hizb, int part}) hizbOfQuarter(int quarter) =>
    (hizb: (quarter - 1) ~/ 4 + 1, part: (quarter - 1) % 4);
