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
///   (`2|1|بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ الٓمٓ`).
AyahDisplayParts ayahDisplayParts(QuranData data, int index) {
  final text = data.textAt(index);
  final ref = data.refAt(index);
  if (ref.ayah != 1 || ref.surah == 1 || ref.surah == 9) {
    return AyahDisplayParts(body: text);
  }
  final bismillah = data.text(const QuranRef(1, 1));
  if (text.startsWith('$bismillah ')) {
    return AyahDisplayParts(
      bismillah: bismillah,
      body: text.substring(bismillah.length + 1),
    );
  }
  return AyahDisplayParts(body: text);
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
