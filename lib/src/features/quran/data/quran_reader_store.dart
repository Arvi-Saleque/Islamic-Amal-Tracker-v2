import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../settings/data/settings_repository.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../domain/quran_daily_items.dart';
import '../domain/quran_models.dart';
import '../domain/quran_download.dart';
import '../domain/quran_translation.dart';
import 'quran_fonts.dart';

// The reader's user data lives in app_settings, which already syncs between
// a user's phones: no new table, no server change (quran.md part 1, 6).
const quranLastReadKey = 'quran.last_read';
const quranBookmarksKey = 'quran.bookmarks';
const quranReaderPrefsKey = 'quran.reader_prefs';
const quranRecentSearchesKey = 'quran.recent_searches';
const quranDailyItemsKey = 'quran.daily_items';
const quranRecentRangesKey = 'quran.recent_ranges';

/// Where the user stopped reading.
class QuranLastRead {
  const QuranLastRead({
    required this.ref,
    required this.page,
    required this.at,
  });

  final QuranRef ref;
  final int page;
  final DateTime at;

  Map<String, Object?> toJson() => {
    'surah': ref.surah,
    'ayah': ref.ayah,
    'page': page,
    'at': at.toUtc().toIso8601String(),
  };

  static QuranLastRead? fromJson(String? raw) {
    final map = _decodeMap(raw);
    if (map == null) return null;
    final surah = _int(map['surah']);
    final ayah = _int(map['ayah']);
    if (surah == null || ayah == null) return null;
    return QuranLastRead(
      ref: QuranRef(surah, ayah),
      page: _int(map['page']) ?? 0,
      at: DateTime.tryParse('${map['at']}')?.toLocal() ?? DateTime(2000),
    );
  }
}

/// Colours a bookmark can have (theme accents, by name so the name stays
/// stable if a colour changes).
enum QuranBookmarkColor { green, blue, amber, rose, purple }

/// A bookmark: one per ayah, with an optional name and a colour.
class QuranBookmark {
  const QuranBookmark({
    required this.id,
    required this.ref,
    required this.createdAt,
    this.label = '',
    this.color = QuranBookmarkColor.green,
  });

  final String id;
  final QuranRef ref;
  final String label;
  final QuranBookmarkColor color;
  final DateTime createdAt;

  QuranBookmark copyWith({String? label, QuranBookmarkColor? color}) =>
      QuranBookmark(
        id: id,
        ref: ref,
        createdAt: createdAt,
        label: label ?? this.label,
        color: color ?? this.color,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'surah': ref.surah,
    'ayah': ref.ayah,
    'label': label,
    'color': color.name,
    'created_at': createdAt.toUtc().toIso8601String(),
  };

  static QuranBookmark? fromMap(Object? value) {
    if (value is! Map) return null;
    final surah = _int(value['surah']);
    final ayah = _int(value['ayah']);
    if (surah == null || ayah == null) return null;
    return QuranBookmark(
      id: '${value['id'] ?? '$surah:$ayah'}',
      ref: QuranRef(surah, ayah),
      label: '${value['label'] ?? ''}'.trim(),
      color: QuranBookmarkColor.values.firstWhere(
        (c) => c.name == value['color'],
        orElse: () => QuranBookmarkColor.green,
      ),
      createdAt:
          DateTime.tryParse('${value['created_at']}')?.toLocal() ??
          DateTime(2000),
    );
  }
}

/// Bookmarks saved in [raw], newest first; bad entries and a second
/// bookmark of the same ayah are dropped.
List<QuranBookmark> quranBookmarksFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return const [];
  }
  if (decoded is! List) return const [];
  final seen = <QuranRef>{};
  final list = <QuranBookmark>[];
  for (final item in decoded) {
    final b = QuranBookmark.fromMap(item);
    if (b != null && seen.add(b.ref)) list.add(b);
  }
  list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
}

/// How a surah opens from the Quran's home and lists: ayah by ayah (the
/// reader), as mushaf pages, or one ayah at a time (story).
enum QuranReadingMode {
  list('list'),
  page('page'),
  story('story');

  const QuranReadingMode(this.id);

  /// Stored in the reader's settings; never change one.
  final String id;

  static QuranReadingMode byId(Object? id) => QuranReadingMode.values
      .firstWhere((m) => m.id == id, orElse: () => QuranReadingMode.list);
}

/// What the reader shows of each ayah ("পড়ার ধরন"): the Arabic alone,
/// with its translations, or word by word.
enum QuranReadingStyle { arabic, translation, wordByWord }

/// কম / মাঝারি / বেশি: the room between lines or between words.
enum QuranSpacing {
  compact('compact'),
  medium('medium'),
  relaxed('relaxed');

  const QuranSpacing(this.id);

  /// Stored in the reader's settings; never change one.
  final String id;

  static QuranSpacing? byId(Object? id) {
    for (final s in QuranSpacing.values) {
      if (s.id == id) return s;
    }
    return null;
  }
}

/// The reader's own look. Null font or size: the defaults (Hafs, and the
/// app's Arabic size from "লেখা ও পড়া").
class QuranReaderPrefs {
  const QuranReaderPrefs({
    this.font,
    this.fontSize,
    this.focusLine = false,
    this.keepScreenOn = true,
    this.translationIds,
    this.wordByWord = false,
    this.readingMode = QuranReadingMode.list,
    this.translationsOff = false,
    this.translationsOrdered = false,
    this.translationSize,
    this.lineHeight,
    this.tafsirId,
    this.tafsirSize,
    this.tafsirLineHeight,
    this.lineSpacing,
    this.wordMeaningsOnTap = false,
    this.wordMeaningSize,
    this.wordSpacing,
    this.wordByWordTranslation = true,
    this.showAyahNumbers = true,
    this.showJuzPage = true,
    this.ayahDividers = false,
    this.hideBarsOnScroll = true,
  });

  final QuranFont? font;
  final double? fontSize;

  /// Tints the ayah being read (the one at the top of the screen). Off
  /// unless turned on: the reader keeps the page plain (Step 04 design).
  final bool focusLine;

  /// Keeps the phone's screen from turning off while a Quran page is open.
  final bool keepScreenOn;

  /// The translations shown under each ayah, by id; null = never picked
  /// (the default one), empty = Arabic only.
  final List<String>? translationIds;

  /// Shows each word with its meaning under it, instead of the ayah as
  /// one line of text.
  final bool wordByWord;

  /// How a surah opens from the home and lists.
  final QuranReadingMode readingMode;

  /// Arabic only for now; the picked translations are kept for later.
  final bool translationsOff;

  /// The reader has set the translations' order: [translationIds] is
  /// shown as it is, its first the primary one. Before that they follow
  /// the settings list.
  final bool translationsOrdered;

  /// The translations' text size; null = the app's Bangla reading size.
  final double? translationSize;

  /// The Arabic's line height; null = the app's, at least 2.
  final double? lineHeight;

  /// The tafsir opened last; the next ayah opens in it too.
  final String? tafsirId;

  /// The tafsir's text size and line height; null = the app's.
  final double? tafsirSize;
  final double? tafsirLineHeight;

  /// "লাইনের ফাঁক"; null = মাঝারি, or [lineHeight] if an older version
  /// set one.
  final QuranSpacing? lineSpacing;

  /// Word by word: each word's meaning shows only once that word is
  /// tapped ("শব্দে চাপলে"), else always under it.
  final bool wordMeaningsOnTap;

  /// The words' meanings' size; null = 80 % of the app's Bangla size.
  final double? wordMeaningSize;

  /// The room between words in word by word; null = মাঝারি.
  final QuranSpacing? wordSpacing;

  /// Word by word: the whole ayah's translations under the words too.
  final bool wordByWordTranslation;

  /// The ayah's number beside it.
  final bool showAyahNumbers;

  /// The lines where a juz, hizb quarter or printed page begins.
  final bool showJuzPage;

  /// A thin line between ayahs (else only space).
  final bool ayahDividers;

  /// Reading down hides the top and bottom bars; up brings them back.
  final bool hideBarsOnScroll;

  /// "পড়ার ধরন" as the settings show it.
  QuranReadingStyle get readingStyle {
    if (wordByWord) return QuranReadingStyle.wordByWord;
    if (translationsOff || pickedTranslationIds.isEmpty) {
      return QuranReadingStyle.arabic;
    }
    return QuranReadingStyle.translation;
  }

  /// [style] chosen; the picked translations are kept for the next time
  /// they show. "অর্থসহ" with none picked brings the default one back.
  QuranReaderPrefs withReadingStyle(QuranReadingStyle style) => switch (style) {
    QuranReadingStyle.arabic => copyWith(
      wordByWord: false,
      translationsOff: true,
    ),
    QuranReadingStyle.translation => copyWith(
      wordByWord: false,
      translationsOff: false,
      translationIds: pickedTranslationIds.isEmpty
          ? quranDefaultTranslationIds
          : null,
    ),
    QuranReadingStyle.wordByWord => copyWith(
      wordByWord: true,
      translationIds: pickedTranslationIds.isEmpty
          ? quranDefaultTranslationIds
          : null,
    ),
  };

  /// The line spacing the settings show: the chosen one, else the nearest
  /// to an older version's [lineHeight], else মাঝারি.
  QuranSpacing lineSpacingOr(ArabicFontSettings app) {
    if (lineSpacing != null) return lineSpacing!;
    final own = lineHeight;
    if (own == null) return QuranSpacing.medium;
    final medium = _baseLineHeight(app);
    if (own < medium - 0.15) return QuranSpacing.compact;
    if (own > medium + 0.2) return QuranSpacing.relaxed;
    return QuranSpacing.medium;
  }

  /// The words' meanings' size.
  double wordMeaningSizeOr(ArabicFontSettings app) =>
      (wordMeaningSize ?? app.effective.banglaSize * 0.8)
          .clamp(minWordMeaningSize, maxWordMeaningSize)
          .toDouble();

  /// The translations' line height: never below 1.45, so Bangla marks
  /// above and below the line are never cut.
  double get translationLineHeight => switch (lineSpacing) {
    QuranSpacing.compact => 1.45,
    QuranSpacing.relaxed => 1.95,
    _ => 1.6,
  };

  static const minWordMeaningSize = 11.0;
  static const maxWordMeaningSize = 24.0;

  /// The picked translations that the app has: in the reader's order once
  /// set, else the settings' order. Ignores [translationsOff].
  List<String> get pickedTranslationIds {
    final picked = translationIds ?? quranDefaultTranslationIds;
    final known = {
      for (final t in quranTranslations) t.id,
      for (final t in quranDownloadTranslations) t.id,
    };
    if (translationsOrdered) {
      return [
        for (final id in picked)
          if (known.contains(id)) id,
      ];
    }
    return [
      for (final t in quranTranslations)
        if (picked.contains(t.id)) t.id,
      for (final t in quranDownloadTranslations)
        if (picked.contains(t.id)) t.id,
    ];
  }

  /// The translations shown under each ayah, the primary one first.
  List<String> get shownTranslationIds => switch (wordByWord) {
    true => wordByWordTranslation ? pickedTranslationIds : const [],
    false => translationsOff ? const [] : pickedTranslationIds,
  };

  static const minTranslationSize = 13.0;
  static const maxTranslationSize = 28.0;
  static const minLineHeight = 1.6;
  static const maxLineHeight = 3.0;
  static const minTafsirLineHeight = 1.3;
  static const maxTafsirLineHeight = 2.4;

  /// The Arabic's line height: the reader's own, else the app's (at
  /// least 2, so the marks above and below never touch).
  double lineHeightOr(ArabicFontSettings app) {
    final base = _baseLineHeight(app);
    final value = switch (lineSpacing) {
      QuranSpacing.compact => base - 0.25,
      QuranSpacing.medium => base,
      QuranSpacing.relaxed => base + 0.45,
      null => lineHeight ?? base,
    };
    // At least 1.8 from the three steps: harakat and madd marks need it.
    final floor = lineSpacing == null ? minLineHeight : 1.8;
    return value.clamp(floor, maxLineHeight).toDouble();
  }

  /// মাঝারি: the app's Arabic line height, at least 2.
  static double _baseLineHeight(ArabicFontSettings app) =>
      app.effective.lineHeight < 2.0 ? 2.0 : app.effective.lineHeight;

  static const minFontSize = 22.0;
  static const maxFontSize = 60.0;

  QuranFont get effectiveFont => font ?? QuranFont.defaultFont;

  double fontSizeOr(ArabicFontSettings app) =>
      (fontSize ?? app.effective.fontSize)
          .clamp(minFontSize, maxFontSize)
          .toDouble();

  QuranReaderPrefs copyWith({
    QuranFont? font,
    double? fontSize,
    bool? focusLine,
    bool? keepScreenOn,
    List<String>? translationIds,
    bool? wordByWord,
    QuranReadingMode? readingMode,
    bool? translationsOff,
    bool? translationsOrdered,
    double? translationSize,
    double? lineHeight,
    String? tafsirId,
    double? tafsirSize,
    double? tafsirLineHeight,
    QuranSpacing? lineSpacing,
    bool? wordMeaningsOnTap,
    double? wordMeaningSize,
    QuranSpacing? wordSpacing,
    bool? wordByWordTranslation,
    bool? showAyahNumbers,
    bool? showJuzPage,
    bool? ayahDividers,
    bool? hideBarsOnScroll,
  }) => QuranReaderPrefs(
    font: font ?? this.font,
    fontSize: fontSize ?? this.fontSize,
    focusLine: focusLine ?? this.focusLine,
    keepScreenOn: keepScreenOn ?? this.keepScreenOn,
    translationIds: translationIds ?? this.translationIds,
    wordByWord: wordByWord ?? this.wordByWord,
    readingMode: readingMode ?? this.readingMode,
    translationsOff: translationsOff ?? this.translationsOff,
    translationsOrdered: translationsOrdered ?? this.translationsOrdered,
    translationSize: translationSize ?? this.translationSize,
    lineHeight: lineHeight ?? this.lineHeight,
    tafsirId: tafsirId ?? this.tafsirId,
    tafsirSize: tafsirSize ?? this.tafsirSize,
    tafsirLineHeight: tafsirLineHeight ?? this.tafsirLineHeight,
    lineSpacing: lineSpacing ?? this.lineSpacing,
    wordMeaningsOnTap: wordMeaningsOnTap ?? this.wordMeaningsOnTap,
    wordMeaningSize: wordMeaningSize ?? this.wordMeaningSize,
    wordSpacing: wordSpacing ?? this.wordSpacing,
    wordByWordTranslation: wordByWordTranslation ?? this.wordByWordTranslation,
    showAyahNumbers: showAyahNumbers ?? this.showAyahNumbers,
    showJuzPage: showJuzPage ?? this.showJuzPage,
    ayahDividers: ayahDividers ?? this.ayahDividers,
    hideBarsOnScroll: hideBarsOnScroll ?? this.hideBarsOnScroll,
  );

  /// "ডিফল্টে ফিরুন": the reading settings back to the start. The picked
  /// translations and their order stay (the downloads are the user's
  /// choice), and so does the tafsir.
  QuranReaderPrefs resetReading() => QuranReaderPrefs(
    translationIds: translationIds,
    translationsOrdered: translationsOrdered,
    tafsirId: tafsirId,
    tafsirSize: tafsirSize,
    tafsirLineHeight: tafsirLineHeight,
  );

  /// Shows or hides translation [id], keeping the others in their order.
  QuranReaderPrefs withTranslation(String id, {required bool shown}) {
    final next = [...pickedTranslationIds]..remove(id);
    if (shown) next.add(id);
    return copyWith(translationIds: next, translationsOff: false);
  }

  /// The picked translations in a new order; the first is the primary.
  QuranReaderPrefs withTranslationOrder(List<String> ids) =>
      copyWith(translationIds: ids, translationsOrdered: true);

  /// [id] moved to the top: the primary translation.
  QuranReaderPrefs withPrimaryTranslation(String id) {
    final next = [...pickedTranslationIds]..remove(id);
    return withTranslationOrder([id, ...next]);
  }

  Map<String, Object?> toJson() => {
    if (font != null) 'font': font!.id,
    if (fontSize != null) 'font_size': fontSize,
    if (focusLine) 'focus_line': true,
    if (!keepScreenOn) 'keep_screen_on': false,
    if (translationIds != null) 'translations': translationIds,
    if (wordByWord) 'word_by_word': true,
    if (readingMode != QuranReadingMode.list) 'reading_mode': readingMode.id,
    if (translationsOff) 'translations_off': true,
    if (translationsOrdered) 'translations_ordered': true,
    if (translationSize != null) 'translation_size': translationSize,
    if (lineHeight != null) 'line_height': lineHeight,
    if (tafsirId != null) 'tafsir': tafsirId,
    if (tafsirSize != null) 'tafsir_size': tafsirSize,
    if (tafsirLineHeight != null) 'tafsir_line_height': tafsirLineHeight,
    if (lineSpacing != null) 'line_spacing': lineSpacing!.id,
    if (wordMeaningsOnTap) 'wbw_on_tap': true,
    if (wordMeaningSize != null) 'wbw_size': wordMeaningSize,
    if (wordSpacing != null) 'wbw_spacing': wordSpacing!.id,
    // Written whenever reading it back would guess wrong (see fromJson).
    if (!wordByWordTranslation || translationsOff)
      'wbw_translation': wordByWordTranslation,
    if (!showAyahNumbers) 'ayah_numbers': false,
    if (!showJuzPage) 'juz_page': false,
    if (ayahDividers) 'ayah_dividers': true,
    if (!hideBarsOnScroll) 'hide_bars': false,
  };

  /// The same settings with the stored [keys] back to their defaults.
  QuranReaderPrefs without(List<String> keys) {
    final map = toJson()..removeWhere((k, _) => keys.contains(k));
    return fromJson(jsonEncode(map));
  }

  /// Reads 'font', or 'font_mode' as the first drafts wrote it. The two
  /// switches are stored only when not at their default.
  static QuranReaderPrefs fromJson(String? raw) {
    final map = _decodeMap(raw);
    if (map == null) return const QuranReaderPrefs();
    final id = map['font'] ?? map['font_mode'];
    final size = map['font_size'];
    final translations = map['translations'];
    return QuranReaderPrefs(
      font: QuranFont.byId(id is String ? id : null),
      fontSize: size is num ? size.toDouble() : null,
      focusLine: map['focus_line'] == true,
      keepScreenOn: map['keep_screen_on'] != false,
      translationIds: translations is List
          ? [
              for (final t in translations)
                if (t is String) t,
            ]
          : null,
      wordByWord: map['word_by_word'] == true,
      readingMode: QuranReadingMode.byId(map['reading_mode']),
      translationsOff: map['translations_off'] == true,
      translationsOrdered: map['translations_ordered'] == true,
      translationSize: _double(map['translation_size']),
      lineHeight: _double(map['line_height']),
      tafsirId: map['tafsir'] is String ? map['tafsir'] as String : null,
      tafsirSize: _double(map['tafsir_size']),
      tafsirLineHeight: _double(map['tafsir_line_height']),
      lineSpacing: QuranSpacing.byId(map['line_spacing']),
      wordMeaningsOnTap: map['wbw_on_tap'] == true,
      wordMeaningSize: _double(map['wbw_size']),
      wordSpacing: QuranSpacing.byId(map['wbw_spacing']),
      // Before this setting, word by word showed the translations unless
      // they were turned off.
      wordByWordTranslation: map['wbw_translation'] is bool
          ? map['wbw_translation'] as bool
          : map['translations_off'] != true,
      showAyahNumbers: map['ayah_numbers'] != false,
      showJuzPage: map['juz_page'] != false,
      ayahDividers: map['ayah_dividers'] == true,
      hideBarsOnScroll: map['hide_bars'] != false,
    );
  }
}

class QuranReaderStore {
  QuranReaderStore(this._settings);

  final SettingsRepository _settings;
  static const _uuid = Uuid();

  Stream<QuranLastRead?> watchLastRead() =>
      _settings.watchSettingValue(quranLastReadKey).map(QuranLastRead.fromJson);

  Future<QuranLastRead?> getLastRead() async =>
      QuranLastRead.fromJson(await _settings.getSettingValue(quranLastReadKey));

  /// Saves where the user is. Nothing is written when the ayah has not
  /// changed (each write is synced).
  Future<void> saveLastRead(
    QuranRef ref, {
    required int page,
    DateTime? now,
  }) async {
    final current = await getLastRead();
    if (current != null && current.ref == ref) return;
    final value = QuranLastRead(
      ref: ref,
      page: page,
      at: now ?? DateTime.now(),
    );
    await _settings.setSettingValue(
      quranLastReadKey,
      jsonEncode(value.toJson()),
    );
  }

  Stream<List<QuranBookmark>> watchBookmarks() => _settings
      .watchSettingValue(quranBookmarksKey)
      .map(quranBookmarksFromJson);

  Future<List<QuranBookmark>> getBookmarks() async => quranBookmarksFromJson(
    await _settings.getSettingValue(quranBookmarksKey),
  );

  Future<void> _saveBookmarks(List<QuranBookmark> list) =>
      _settings.setSettingValue(
        quranBookmarksKey,
        jsonEncode([for (final b in list) b.toJson()]),
      );

  /// Adds a bookmark on [ref], or returns the one already there.
  Future<QuranBookmark> addBookmark(
    QuranRef ref, {
    String label = '',
    DateTime? now,
  }) async {
    final list = await getBookmarks();
    for (final b in list) {
      if (b.ref == ref) return b;
    }
    final bookmark = QuranBookmark(
      id: _uuid.v4(),
      ref: ref,
      label: label.trim(),
      createdAt: now ?? DateTime.now(),
    );
    await _saveBookmarks([bookmark, ...list]);
    return bookmark;
  }

  Future<void> removeBookmark(QuranRef ref) async {
    final list = await getBookmarks();
    final next = [
      for (final b in list)
        if (b.ref != ref) b,
    ];
    if (next.length != list.length) await _saveBookmarks(next);
  }

  Future<void> updateBookmark(
    QuranRef ref, {
    String? label,
    QuranBookmarkColor? color,
  }) async {
    final list = await getBookmarks();
    await _saveBookmarks([
      for (final b in list)
        if (b.ref == ref) b.copyWith(label: label?.trim(), color: color) else b,
    ]);
  }

  Stream<QuranReaderPrefs> watchPrefs() => _settings
      .watchSettingValue(quranReaderPrefsKey)
      .map(QuranReaderPrefs.fromJson);

  Future<void> savePrefs(QuranReaderPrefs prefs) => _settings.setSettingValue(
    quranReaderPrefsKey,
    jsonEncode(prefs.toJson()),
  );

  Stream<List<String>> watchRecentSearches() => _settings
      .watchSettingValue(quranRecentSearchesKey)
      .map(quranRecentSearchesFromJson);

  /// Puts [query] first among the recent searches (once, ignoring case),
  /// keeping the newest [quranRecentSearchLimit].
  Future<void> addRecentSearch(String query) async {
    final text = query.trim();
    if (text.isEmpty) return;
    final list = quranRecentSearchesFromJson(
      await _settings.getSettingValue(quranRecentSearchesKey),
    );
    final next = [
      text,
      for (final q in list)
        if (q.toLowerCase() != text.toLowerCase()) q,
    ].take(quranRecentSearchLimit).toList();
    await _settings.setSettingValue(quranRecentSearchesKey, jsonEncode(next));
  }

  Future<void> clearRecentSearches() =>
      _settings.setSettingValue(quranRecentSearchesKey, jsonEncode(const []));

  /// Takes [query] out of the recent searches.
  Future<void> removeRecentSearch(String query) async {
    final list = quranRecentSearchesFromJson(
      await _settings.getSettingValue(quranRecentSearchesKey),
    );
    final next = [
      for (final q in list)
        if (q != query) q,
    ];
    if (next.length != list.length) {
      await _settings.setSettingValue(quranRecentSearchesKey, jsonEncode(next));
    }
  }

  /// Puts back a list taken away (the undo of "সব মুছুন").
  Future<void> restoreRecentSearches(List<String> list) =>
      _settings.setSettingValue(
        quranRecentSearchesKey,
        jsonEncode(list.take(quranRecentSearchLimit).toList()),
      );

  /// Ayahs opened from "আয়াত বাছুন", newest first ("2:255-257"); kept
  /// apart from the word searches.
  Stream<List<String>> watchRecentRanges() => _settings
      .watchSettingValue(quranRecentRangesKey)
      .map(quranRecentSearchesFromJson);

  Future<void> addRecentRange(String key) async {
    final list = quranRecentSearchesFromJson(
      await _settings.getSettingValue(quranRecentRangesKey),
    );
    final next = [
      key,
      for (final k in list)
        if (k != key) k,
    ].take(quranRecentSearchLimit).toList();
    await _settings.setSettingValue(quranRecentRangesKey, jsonEncode(next));
  }

  /// The home's "প্রতিদিনের তিলাওয়াত", as the user arranged it (the
  /// default until then).
  Stream<List<QuranDailyItem>> watchDailyItems() => _settings
      .watchSettingValue(quranDailyItemsKey)
      .map(quranDailyItemsFromJson);

  Future<void> saveDailyItems(List<QuranDailyItem> items) => _settings
      .setSettingValue(quranDailyItemsKey, quranDailyItemsToJson(items));

  /// Back to the default list.
  Future<void> resetDailyItems() => saveDailyItems(quranDefaultDailyItems);
}

/// How many recent searches are kept.
const quranRecentSearchLimit = 12;

List<String> quranRecentSearchesFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return [
      for (final q in decoded)
        if (q is String && q.trim().isNotEmpty) q,
    ].take(quranRecentSearchLimit).toList();
  } on FormatException {
    return const [];
  }
}

final quranReaderStoreProvider = Provider<QuranReaderStore>(
  (ref) => QuranReaderStore(ref.watch(settingsRepositoryProvider)),
);

final quranLastReadProvider = StreamProvider<QuranLastRead?>(
  (ref) => ref.watch(quranReaderStoreProvider).watchLastRead(),
);

final quranBookmarksProvider = StreamProvider<List<QuranBookmark>>(
  (ref) => ref.watch(quranReaderStoreProvider).watchBookmarks(),
);

/// The reading settings while the Aa sheet is open and not yet saved;
/// null otherwise. The reader draws with them, so every change shows at
/// once; "সম্পন্ন" saves them, closing the sheet any other way drops them.
class QuranReaderPrefsDraft extends Notifier<QuranReaderPrefs?> {
  @override
  QuranReaderPrefs? build() => null;

  void set(QuranReaderPrefs? prefs) => state = prefs;
}

final quranReaderPrefsDraftProvider =
    NotifierProvider<QuranReaderPrefsDraft, QuranReaderPrefs?>(
      QuranReaderPrefsDraft.new,
    );

/// The reader's settings: the sheet's draft while it is open, else the
/// saved ones.
final quranReaderPrefsProvider = StreamProvider<QuranReaderPrefs>((ref) {
  final draft = ref.watch(quranReaderPrefsDraftProvider);
  if (draft != null) return Stream.value(draft);
  return ref.watch(quranReaderStoreProvider).watchPrefs();
});

final quranRecentSearchesProvider = StreamProvider<List<String>>(
  (ref) => ref.watch(quranReaderStoreProvider).watchRecentSearches(),
);

final quranRecentRangesProvider = StreamProvider<List<String>>(
  (ref) => ref.watch(quranReaderStoreProvider).watchRecentRanges(),
);

final quranDailyItemsProvider = StreamProvider<List<QuranDailyItem>>(
  (ref) => ref.watch(quranReaderStoreProvider).watchDailyItems(),
);

Map<String, Object?>? _decodeMap(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    return decoded is Map ? decoded.cast<String, Object?>() : null;
  } on FormatException {
    return null;
  }
}

int? _int(Object? v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v'));

double? _double(Object? v) => v is num ? v.toDouble() : null;
