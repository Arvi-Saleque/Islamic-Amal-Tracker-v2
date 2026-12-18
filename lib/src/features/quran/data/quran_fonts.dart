import '../../dua/presentation/widgets/quran_arabic_text.dart';
import '../../settings/data/text_reading_settings_repository.dart';

/// A font the Quran reader offers: every Arabic font of the app (the owner,
/// 2026-12-18: "existing fonts stay"), then fonts only the reader has.
class QuranFont {
  const QuranFont._(this.id, this.family, {this.appMode});

  /// One of the app's Arabic fonts ("লেখা ও পড়া"); [id] is its stored name.
  QuranFont.app(ArabicFontMode mode)
    : this._(mode.name, QuranArabicText.fontFamilyFor(mode), appMode: mode);

  /// Kitab (Quran Academy, OFL), made for Quranic text.
  static const kitab = QuranFont._('kitab', 'Kitab');

  /// Fonts only the reader has.
  static const readerOnly = [kitab];

  /// The reader's default: KFGQPC Hafs, the Madani mushaf's font, made for
  /// this Uthmani text (`ArabicFontMode.notoNaskh` is Hafs's legacy name).
  static final defaultFont = QuranFont.app(ArabicFontMode.notoNaskh);

  /// What the reader's font picker lists, in order.
  static List<QuranFont> get choices => [
    for (final mode in arabicFontChoices) QuranFont.app(mode),
    ...readerOnly,
  ];

  /// The font saved as [id]; null when unknown. The removed IndoPak font's
  /// old name reads as Noorehuda, as elsewhere in the app.
  static QuranFont? byId(String? id) {
    if (id == null) return null;
    if (id == ArabicFontMode.noorehuda.name) {
      return QuranFont.app(ArabicFontMode.noorehudaText);
    }
    for (final font in readerOnly) {
      if (font.id == id) return font;
    }
    for (final mode in ArabicFontMode.values) {
      if (mode.name == id) return QuranFont.app(mode);
    }
    return null;
  }

  final String id;
  final String family;

  /// Set for the app's own fonts.
  final ArabicFontMode? appMode;

  @override
  bool operator ==(Object other) => other is QuranFont && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'QuranFont($id)';
}
