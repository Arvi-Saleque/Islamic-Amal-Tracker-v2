import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../settings/data/settings_repository.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../domain/quran_models.dart';

// The reader's user data lives in app_settings, which already syncs between
// a user's phones: no new table, no server change (quran.md part 1, 6).
const quranLastReadKey = 'quran.last_read';
const quranBookmarksKey = 'quran.bookmarks';
const quranReaderPrefsKey = 'quran.reader_prefs';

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

/// The reader's own look. Null font or size: the app's Arabic setting
/// ("লেখা ও পড়া") is used.
class QuranReaderPrefs {
  const QuranReaderPrefs({this.fontMode, this.fontSize});

  final ArabicFontMode? fontMode;
  final double? fontSize;

  static const minFontSize = 22.0;
  static const maxFontSize = 60.0;

  /// The reader's default font: KFGQPC Hafs, the Madani mushaf's font,
  /// made for this Uthmani text.
  static const defaultFontMode = ArabicFontMode.notoNaskh;

  ArabicFontMode get effectiveFontMode => fontMode ?? defaultFontMode;

  double fontSizeOr(ArabicFontSettings app) =>
      (fontSize ?? app.effective.fontSize)
          .clamp(minFontSize, maxFontSize)
          .toDouble();

  QuranReaderPrefs copyWith({ArabicFontMode? fontMode, double? fontSize}) =>
      QuranReaderPrefs(
        fontMode: fontMode ?? this.fontMode,
        fontSize: fontSize ?? this.fontSize,
      );

  Map<String, Object?> toJson() => {
    if (fontMode != null) 'font_mode': fontMode!.name,
    if (fontSize != null) 'font_size': fontSize,
  };

  static QuranReaderPrefs fromJson(String? raw) {
    final map = _decodeMap(raw);
    if (map == null) return const QuranReaderPrefs();
    final modeName = map['font_mode'];
    ArabicFontMode? mode;
    for (final m in ArabicFontMode.values) {
      if (m.name == modeName) mode = m;
    }
    // The removed IndoPak font's name reads as Noorehuda, as elsewhere.
    if (mode == ArabicFontMode.noorehuda) mode = ArabicFontMode.noorehudaText;
    final size = map['font_size'];
    return QuranReaderPrefs(
      fontMode: mode,
      fontSize: size is num ? size.toDouble() : null,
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

final quranReaderPrefsProvider = StreamProvider<QuranReaderPrefs>(
  (ref) => ref.watch(quranReaderStoreProvider).watchPrefs(),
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
