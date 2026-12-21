/// A translation of the Quran's meanings that the reader can show under
/// each ayah. Every file is kept exactly as its source gives it (the
/// sources' terms): the app shows it, never changes it.
/// How a translation's file is written.
enum QuranTranslationFormat {
  /// Tanzil's text file: `surah|ayah|text` lines, then its notice.
  tanzilText,

  /// QuranEnc's SQLite rows (sura, aya, translation, footnotes), copied
  /// as they are into one JSON file: `{"version", "ayahs": [[sura, aya,
  /// translation, footnotes], ...]}`.
  quranEncJson,

  /// QUL's tafsir JSON, as downloaded: `{"surah:ayah": {"text",
  /// "ayah_keys"?}}` for the ayah that starts a group, and
  /// `{"surah:ayah": "start surah:ayah"}` for the others in that group.
  qulTafsirJson,
}

class QuranTranslationInfo {
  const QuranTranslationInfo({
    required this.id,
    required this.asset,
    required this.format,
    required this.version,
    required this.languageCode,
    required this.nameBn,
    required this.nameEn,
    required this.sourceName,
    required this.sourceUrl,
  });

  /// Stored in the reader's settings; never change one.
  final String id;

  /// The source's file, as downloaded (see [format]).
  final String asset;
  final QuranTranslationFormat format;

  /// The source's version number, shown with the source (QuranEnc's
  /// terms ask for it).
  final String version;

  final String languageCode;

  /// The translator's name in Bangla and in English.
  final String nameBn;
  final String nameEn;

  /// Where the file came from, for the credits.
  final String sourceName;
  final String sourceUrl;

  String name(String localeCode) => localeCode == 'bn' ? nameBn : nameEn;

  /// The registered translation with [id], or null.
  static QuranTranslationInfo? byId(String? id) {
    for (final t in quranTranslations) {
      if (t.id == id) return t;
    }
    return null;
  }
}

/// Muhiuddin Khan's Bangla translation from Tanzil (`bn.bengali`, last
/// updated 30 April 2011). Tanzil's terms: verbatim, with its notice and a
/// link to tanzil.net, not for sale.
const quranTranslationBnKhan = QuranTranslationInfo(
  id: 'bn.bengali',
  asset: 'assets/quran/bn.bengali.txt',
  format: QuranTranslationFormat.tanzilText,
  version: '2011-04-30',
  languageCode: 'bn',
  nameBn: 'মুহিউদ্দীন খান',
  nameEn: 'Muhiuddin Khan',
  sourceName: 'Tanzil',
  sourceUrl: 'https://tanzil.net/trans/',
);

/// Dr. Abu Bakr Muhammad Zakaria's Bangla translation with his footnotes,
/// from QuranEnc (`bengali_zakaria`, version 1.1.1). QuranEnc's terms: no
/// change to the text, name QuranEnc and the version, keep it updated.
const quranTranslationBnZakaria = QuranTranslationInfo(
  id: 'bengali_zakaria',
  asset: 'assets/quran/bengali_zakaria.json',
  format: QuranTranslationFormat.quranEncJson,
  version: '1.1.1',
  languageCode: 'bn',
  nameBn: 'ড. আবু বকর মুহাম্মাদ যাকারিয়া',
  nameEn: 'Dr. Abu Bakr Muhammad Zakaria',
  sourceName: 'QuranEnc',
  sourceUrl: 'https://quranenc.com/en/browse/bengali_zakaria',
);

/// Every translation that comes with the app, in the order the settings
/// list them. The first one shows until the reader picks.
const quranTranslations = <QuranTranslationInfo>[
  quranTranslationBnZakaria,
  quranTranslationBnKhan,
];

/// Shown when the reader has never picked: the first one.
List<String> get quranDefaultTranslationIds => [quranTranslations.first.id];

/// One translation, loaded: a text for every ayah in the Quran's order
/// (index 0 = 1:1), and the source's own notice.
class QuranTranslation {
  const QuranTranslation({
    required this.info,
    required this.texts,
    required this.notice,
    this.footnotes,
    this.groupStarts,
    this.fileVersion,
  });

  final QuranTranslationInfo info;

  /// The version the file itself names (QuranEnc writes one), if any.
  final String? fileVersion;

  /// The source's version: the file's own, else the registered one; ''
  /// when neither says.
  String get version {
    final own = fileVersion?.trim() ?? '';
    return own.isNotEmpty ? own : info.version;
  }

  /// How many notes the ayah's translation marks ("[১]", "[2]"); 1 when
  /// it has notes but no marks, 0 when it has none.
  int footnoteCountAt(int index) {
    if (footnoteAt(index) == null) return 0;
    final marks = RegExp(r'\[[০-৯0-9]+\]').allMatches(texts[index]).length;
    return marks == 0 ? 1 : marks;
  }

  final List<String> texts;
  final String notice;

  /// The translator's notes per ayah ("" = none); null when the source has
  /// none. They may hold `<b>` for bold.
  final List<String>? footnotes;

  /// For a source that explains several ayahs together: the index of the
  /// first ayah of each ayah's group. Null when every ayah stands alone.
  final List<int>? groupStarts;

  String textAt(int index) => texts[index];

  /// The ayahs explained together with [index], first and last (both
  /// inclusive); `(index, index)` for an ayah on its own.
  ({int first, int last}) groupAt(int index) {
    final starts = groupStarts;
    if (starts == null) return (first: index, last: index);
    final first = starts[index];
    var last = index;
    while (last + 1 < starts.length && starts[last + 1] == first) {
      last++;
    }
    return (first: first, last: last);
  }

  /// The ayah's notes, or null.
  String? footnoteAt(int index) {
    final note = footnotes?[index].trim();
    return note == null || note.isEmpty ? null : note;
  }

  /// The ayah's notes, one for each mark in its translation (see
  /// [splitQuranFootnotes]); empty when it has none.
  List<QuranFootnote> footnoteListAt(int index) {
    final note = footnoteAt(index);
    if (note == null) return const [];
    return splitQuranFootnotes(texts[index], note);
  }
}

/// One translator's note: the number its mark carries in the translation
/// ("[২]" is 2; 0 when the text has no mark for it) and its text, exactly
/// as the source gives it.
class QuranFootnote {
  const QuranFootnote({required this.number, required this.text});

  final int number;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is QuranFootnote && other.number == number && other.text == text;

  @override
  int get hashCode => Object.hash(number, text);

  @override
  String toString() => 'QuranFootnote($number, $text)';
}

/// "[১]" or "[12]" in a translation: a mark that points to a note.
final quranFootnoteMark = RegExp(r'\[([০-৯0-9]+)\]');

/// The number written with Bangla or Latin digits ("১২" is 12).
int quranMarkNumber(String digits) {
  var n = 0;
  for (final c in digits.runes) {
    final d = c >= 0x09E6 && c <= 0x09EF ? c - 0x09E6 : c - 0x30;
    n = n * 10 + d;
  }
  return n;
}

/// The numbers of the marks in [translation], in their order.
List<int> quranFootnoteMarks(String translation) => [
  for (final m in quranFootnoteMark.allMatches(translation))
    quranMarkNumber(m.group(1)!),
];

/// [note] split into one note per mark of [translation]. QuranEnc writes
/// an ayah's notes as one text in which each note starts a line with its
/// mark ("[২] …", sometimes inside `<b>`). Nothing is changed or dropped:
/// what comes before the first mark (a heading) stays with the first note.
/// When the marks and the notes don't line up one to one (a mark twice, a
/// note missing, a list inside a note numbered the same way), the whole
/// text is kept as one note, so a note is never cut in the wrong place.
List<QuranFootnote> splitQuranFootnotes(String translation, String note) {
  final text = note.trim();
  if (text.isEmpty) return const [];
  final marks = quranFootnoteMarks(translation);
  final whole = [
    QuranFootnote(number: marks.length == 1 ? marks.first : 0, text: text),
  ];
  if (marks.length < 2 || marks.toSet().length != marks.length) return whole;
  final starts = <int>[];
  var from = 0;
  for (final number in marks) {
    final digits = '$number|${_banglaDigits(number)}';
    final start = RegExp(
      '(?:^|\\n)[ \\t]*(?:<b>\\s*)?\\[0*(?:$digits)\\]',
    ).firstMatch(text.substring(from));
    if (start == null) return whole;
    var at = from + start.start;
    if (text[at] == '\n') at++;
    starts.add(at);
    from = from + start.end;
  }
  // Any other mark at a line's start would be a note with no mark in the
  // translation: the split could not be trusted.
  final allStarts = RegExp(
    r'(?:^|\n)[ \t]*(?:<b>\s*)?\[[০-৯0-9]+\]',
  ).allMatches(text).length;
  if (allStarts != marks.length) return whole;
  return [
    for (var i = 0; i < marks.length; i++)
      QuranFootnote(
        number: marks[i],
        text: text
            .substring(
              i == 0 ? 0 : starts[i],
              i + 1 < starts.length ? starts[i + 1] : text.length,
            )
            .trim(),
      ),
  ];
}

String _banglaDigits(int n) =>
    String.fromCharCodes([for (final c in '$n'.runes) 0x09E6 + c - 0x30]);

/// Whether [info] comes from QuranEnc, whose terms ask that its name, the
/// version and "Source: QuranEnc.com" go wherever its text is shown.
bool isQuranEncSource(QuranTranslationInfo info) =>
    info.sourceName.toLowerCase().contains('quranenc');
