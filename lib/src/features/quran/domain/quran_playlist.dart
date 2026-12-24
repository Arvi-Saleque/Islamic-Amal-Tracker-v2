import 'dart:convert';

import 'quran_audio.dart';
import 'quran_audio_playback.dart';
import 'quran_models.dart';

/// Audio playlists, Phase 01 (docs/notes/quran-playlist.md): the data
/// and its rules only. A playlist is the user's own order of Quran
/// references to listen to; it holds no Arabic text, translation or audio
/// file, so deleting one never touches a download, bookmark or collection.

/// What one entry of a playlist covers.
enum QuranPlaylistEntryKind {
  /// A whole surah (its range comes from the Quran data, never stored).
  surah('surah'),

  /// One ayah.
  ayah('ayah'),

  /// An inclusive range, possibly over several surahs.
  range('range');

  const QuranPlaylistEntryKind(this.id);

  /// Stored; never change one.
  final String id;

  static QuranPlaylistEntryKind? byId(Object? id) {
    for (final k in values) {
      if (k.id == id) return k;
    }
    return null;
  }
}

/// The longest playlist name.
const quranPlaylistNameMax = 50;

/// Why a playlist change was refused.
enum QuranPlaylistError {
  /// Empty after trimming.
  emptyName,

  /// Another playlist already has this name (case and spaces ignored).
  nameTaken,

  /// No playlist, or no entry, with that id.
  notFound,

  /// A reference outside the Quran, or a range that runs backwards.
  invalidReference,

  /// A move to a place the list does not have, or an order that is not
  /// the same entries.
  invalidPosition,

  /// A reciter or quality the app does not have.
  unknownAudio,

  /// The saved playlists were written by a newer app version; they are
  /// left untouched rather than rewritten in an older format.
  newerData,

  /// Nothing chosen to add, or nothing of it could be added (Phase 03).
  emptySelection,

  /// Another account signed in while the change was being made; nothing
  /// was written (Phase 03).
  accountChanged,

  /// Listening settings outside the choices offered (Phase 05).
  invalidSettings,
}

class QuranPlaylistException implements Exception {
  const QuranPlaylistException(this.error);

  final QuranPlaylistError error;

  @override
  String toString() => 'QuranPlaylistException(${error.name})';
}

/// What an entry points at, before it has an id: used to add an entry
/// or to change what an existing one covers.
class QuranPlaylistTarget {
  QuranPlaylistTarget.surah(int surah)
    : kind = QuranPlaylistEntryKind.surah,
      start = QuranRef(surah, 1),
      end = QuranRef(surah, 1);

  const QuranPlaylistTarget.ayah(QuranRef ayah)
    : kind = QuranPlaylistEntryKind.ayah,
      start = ayah,
      end = ayah;

  QuranPlaylistTarget.range(QuranRange range)
    : kind = QuranPlaylistEntryKind.range,
      start = range.start,
      end = range.end;

  final QuranPlaylistEntryKind kind;
  final QuranRef start;
  final QuranRef end;

  QuranPlaylistEntry toEntry({
    required String id,
    required DateTime addedAt,
    String? requestId,
  }) => switch (kind) {
    QuranPlaylistEntryKind.surah => QuranPlaylistEntry.surah(
      id: id,
      surah: start.surah,
      addedAt: addedAt,
      requestId: requestId,
    ),
    QuranPlaylistEntryKind.ayah => QuranPlaylistEntry.ayah(
      id: id,
      ayah: start,
      addedAt: addedAt,
      requestId: requestId,
    ),
    QuranPlaylistEntryKind.range => QuranPlaylistEntry.range(
      id: id,
      range: QuranRange(start, end),
      addedAt: addedAt,
      requestId: requestId,
    ),
  };
}

/// One entry: a whole surah, one ayah or a range, in the playlist's order.
/// The same reference may appear more than once on purpose (repetition
/// for memorization); each entry has its own [id].
class QuranPlaylistEntry {
  const QuranPlaylistEntry._({
    required this.id,
    required this.kind,
    required this.start,
    required this.end,
    required this.addedAt,
    this.requestId,
  });

  factory QuranPlaylistEntry.surah({
    required String id,
    required int surah,
    required DateTime addedAt,
    String? requestId,
  }) => QuranPlaylistEntry._(
    id: id,
    kind: QuranPlaylistEntryKind.surah,
    start: QuranRef(surah, 1),
    end: QuranRef(surah, 1),
    addedAt: addedAt,
    requestId: requestId,
  );

  factory QuranPlaylistEntry.ayah({
    required String id,
    required QuranRef ayah,
    required DateTime addedAt,
    String? requestId,
  }) => QuranPlaylistEntry._(
    id: id,
    kind: QuranPlaylistEntryKind.ayah,
    start: ayah,
    end: ayah,
    addedAt: addedAt,
    requestId: requestId,
  );

  factory QuranPlaylistEntry.range({
    required String id,
    required QuranRange range,
    required DateTime addedAt,
    String? requestId,
  }) => QuranPlaylistEntry._(
    id: id,
    kind: QuranPlaylistEntryKind.range,
    start: range.start,
    end: range.end,
    addedAt: addedAt,
    requestId: requestId,
  );

  final String id;
  final QuranPlaylistEntryKind kind;

  /// For a surah: (surah, 1); for an ayah: the ayah; for a range: its ends.
  final QuranRef start;
  final QuranRef end;
  final DateTime addedAt;

  /// The submission that added it: a second submission with the same id
  /// (a double tap) adds nothing.
  final String? requestId;

  int get surah => start.surah;

  /// The ayahs this entry plays, from the Quran data.
  QuranRange rangeIn(QuranData data) => switch (kind) {
    QuranPlaylistEntryKind.surah => QuranRange(
      QuranRef(start.surah, 1),
      QuranRef(start.surah, data.surah(start.surah).ayahCount),
    ),
    QuranPlaylistEntryKind.ayah => QuranRange(start, start),
    QuranPlaylistEntryKind.range => QuranRange(start, end),
  };

  int ayahCountIn(QuranData data) {
    final r = rangeIn(data);
    return data.indexOf(r.end) - data.indexOf(r.start) + 1;
  }

  /// Whether every reference is in the Quran and a range runs forwards.
  bool isValidIn(QuranData data) => switch (kind) {
    QuranPlaylistEntryKind.surah =>
      start.surah >= 1 && start.surah <= QuranData.surahCount,
    QuranPlaylistEntryKind.ayah => data.isValid(start),
    QuranPlaylistEntryKind.range =>
      data.isValid(start) &&
          data.isValid(end) &&
          data.indexOf(start) <= data.indexOf(end),
  };

  /// The same Quran reference (not the same entry).
  bool sameReference(QuranPlaylistEntry o) =>
      o.kind == kind &&
      o.start == start &&
      (kind != QuranPlaylistEntryKind.range || o.end == end);

  QuranPlaylistEntry withId(String id) => QuranPlaylistEntry._(
    id: id,
    kind: kind,
    start: start,
    end: end,
    addedAt: addedAt,
  );

  /// The same entry (id kept) pointing at another reference.
  QuranPlaylistEntry retargeted(QuranPlaylistTarget target) =>
      QuranPlaylistEntry._(
        id: id,
        kind: target.kind,
        start: target.start,
        end: target.end,
        addedAt: addedAt,
        requestId: requestId,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'k': kind.id,
    's': start.surah,
    if (kind != QuranPlaylistEntryKind.surah) 'a': start.ayah,
    if (kind == QuranPlaylistEntryKind.range) ...{
      's2': end.surah,
      'a2': end.ayah,
    },
    'at': addedAt.toUtc().toIso8601String(),
    'rq': ?requestId,
  };

  /// Null for anything that is not a well-formed entry (checked against
  /// the Quran data separately, when it is loaded).
  static QuranPlaylistEntry? fromMap(Object? value) {
    if (value is! Map) return null;
    final id = value['id'];
    final kind = QuranPlaylistEntryKind.byId(value['k']);
    final s = _int(value['s']);
    if (id is! String || id.isEmpty || kind == null || s == null) return null;
    final at = _date(value['at']);
    final rq = value['rq'] is String ? value['rq'] as String : null;
    switch (kind) {
      case QuranPlaylistEntryKind.surah:
        return QuranPlaylistEntry.surah(
          id: id,
          surah: s,
          addedAt: at,
          requestId: rq,
        );
      case QuranPlaylistEntryKind.ayah:
        final a = _int(value['a']);
        if (a == null) return null;
        return QuranPlaylistEntry.ayah(
          id: id,
          ayah: QuranRef(s, a),
          addedAt: at,
          requestId: rq,
        );
      case QuranPlaylistEntryKind.range:
        final a = _int(value['a']);
        final s2 = _int(value['s2']);
        final a2 = _int(value['a2']);
        if (a == null || s2 == null || a2 == null) return null;
        return QuranPlaylistEntry.range(
          id: id,
          range: QuranRange(QuranRef(s, a), QuranRef(s2, a2)),
          addedAt: at,
          requestId: rq,
        );
    }
  }
}

/// A named, ordered list of entries, with an optional reciter and
/// quality to play it in (else the listener's usual choice).
/// Where a playlist starts when its Play is pressed (Phase 05). No longer
/// used (2026-12-24: a playlist always goes on where it stopped); kept so
/// settings saved before still read.
enum QuranPlaylistStart {
  /// Always from its first entry.
  beginning('start'),

  /// Where it stopped last time on this phone; from the start once it was
  /// played to its end.
  lastPlace('last');

  const QuranPlaylistStart(this.id);

  /// Stored; never change one.
  final String id;

  static QuranPlaylistStart? byId(Object? id) {
    for (final v in values) {
      if (v.id == id) return v;
    }
    return null;
  }
}

/// A playlist's own way of being listened to (Playlist Phase 05,
/// docs/notes/quran-playlist.md): used by itself every time the playlist
/// plays, so nothing has to be set again. A playlist without these plays
/// as before: the player's current options, once, from the start.
class QuranPlaylistListening {
  const QuranPlaylistListening({
    this.ayahPlays = 1,
    this.gap = QuranGapMode.off,
    this.playlistPlays = 1,
    this.speed,
    this.start = QuranPlaylistStart.beginning,
  });

  /// How many times each ayah is recited (one of [quranRepeatChoices];
  /// 0 = until Next).
  final int ayahPlays;

  /// Silence after each recitation.
  final QuranGapMode gap;

  /// How many times the whole playlist is played (one of
  /// [quranRepeatChoices]; 0 = without end).
  final int playlistPlays;

  /// One of [quranSpeedChoices]; null keeps the player's speed.
  final double? speed;
  final QuranPlaylistStart start;

  bool get isValid =>
      quranRepeatChoices.contains(ayahPlays) &&
      quranRepeatChoices.contains(playlistPlays) &&
      (speed == null || quranSpeedChoices.contains(speed));

  /// The player's options for this playlist; [currentSpeed] when it has
  /// no speed of its own.
  QuranPlaybackOptions optionsWith(double currentSpeed) => QuranPlaybackOptions(
    ayahPlays: ayahPlays,
    rangePlays: playlistPlays,
    gap: gap,
    speed: speed ?? currentSpeed,
  );

  QuranPlaylistListening copyWith({
    int? ayahPlays,
    QuranGapMode? gap,
    int? playlistPlays,
    double? speed,
    bool clearSpeed = false,
    QuranPlaylistStart? start,
  }) => QuranPlaylistListening(
    ayahPlays: ayahPlays ?? this.ayahPlays,
    gap: gap ?? this.gap,
    playlistPlays: playlistPlays ?? this.playlistPlays,
    speed: clearSpeed ? null : (speed ?? this.speed),
    start: start ?? this.start,
  );

  Map<String, Object?> toJson() => {
    'ap': ayahPlays,
    'g': gap.name,
    'pp': playlistPlays,
    'sp': ?speed,
    'st': start.id,
  };

  /// Null for anything that is not valid settings (the playlist then
  /// plays as one without settings).
  static QuranPlaylistListening? fromMap(Object? value) {
    if (value is! Map) return null;
    final ap = value['ap'];
    final pp = value['pp'];
    final sp = value['sp'];
    final gap = QuranGapMode.values
        .where((g) => g.name == value['g'])
        .firstOrNull;
    final start =
        QuranPlaylistStart.byId(value['st']) ?? QuranPlaylistStart.beginning;
    if (ap is! int || pp is! int || gap == null) return null;
    if (sp != null && sp is! num) return null;
    final l = QuranPlaylistListening(
      ayahPlays: ap,
      gap: gap,
      playlistPlays: pp,
      speed: (sp as num?)?.toDouble(),
      start: start,
    );
    return l.isValid ? l : null;
  }

  @override
  bool operator ==(Object other) =>
      other is QuranPlaylistListening &&
      other.ayahPlays == ayahPlays &&
      other.gap == gap &&
      other.playlistPlays == playlistPlays &&
      other.speed == speed &&
      other.start == start;

  @override
  int get hashCode => Object.hash(ayahPlays, gap, playlistPlays, speed, start);

  @override
  String toString() =>
      'ayah×$ayahPlays gap ${gap.name} playlist×$playlistPlays '
      'speed ${speed ?? '-'} ${start.id}';
}

class QuranPlaylist {
  const QuranPlaylist({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.entries = const [],
    this.reciterId,
    this.quality,
    this.listening,
  });

  final String id;
  final String name;

  /// Its own way of being listened to (Phase 05); null plays as before.
  final QuranPlaylistListening? listening;

  /// In the user's own order, repeats included.
  final List<QuranPlaylistEntry> entries;
  final String? reciterId;
  final QuranAudioQuality? quality;
  final DateTime createdAt;
  final DateTime updatedAt;

  int get entryCount => entries.length;

  /// Every entry's ayahs added up; an entry repeated on purpose counts
  /// each time.
  int ayahCountIn(QuranData data) =>
      entries.fold(0, (n, e) => n + e.ayahCountIn(data));

  /// The ranges to play, in order (for multi-range playback later).
  List<QuranRange> rangesIn(QuranData data) => [
    for (final e in entries) e.rangeIn(data),
  ];

  QuranPlaylist copyWith({
    String? name,
    List<QuranPlaylistEntry>? entries,
    String? reciterId,
    QuranAudioQuality? quality,
    bool clearAudio = false,
    QuranPlaylistListening? listening,
    bool clearListening = false,
    DateTime? updatedAt,
  }) => QuranPlaylist(
    id: id,
    name: name ?? this.name,
    entries: entries ?? this.entries,
    reciterId: clearAudio ? null : (reciterId ?? this.reciterId),
    quality: clearAudio ? null : (quality ?? this.quality),
    listening: clearListening ? null : (listening ?? this.listening),
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'entries': [for (final e in entries) e.toJson()],
    'reciter': ?reciterId,
    'kbps': ?quality?.kbps,
    'listen': ?listening?.toJson(),
    'created': createdAt.toUtc().toIso8601String(),
    'updated': updatedAt.toUtc().toIso8601String(),
  };

  /// Null for anything that is not a playlist; entries that are broken
  /// (or, with [data], outside the Quran) are dropped, the rest kept.
  static QuranPlaylist? fromMap(Object? value, {QuranData? data}) {
    if (value is! Map) return null;
    final id = value['id'];
    final name = value['name'];
    if (id is! String || id.isEmpty || name is! String) return null;
    final clean = quranPlaylistCleanName(name);
    if (clean.isEmpty) return null;
    final raw = value['entries'];
    final seen = <String>{};
    final entries = <QuranPlaylistEntry>[
      if (raw is List)
        for (final e in raw)
          if (QuranPlaylistEntry.fromMap(e) case final entry?)
            if ((data == null || entry.isValidIn(data)) && seen.add(entry.id))
              entry,
    ];
    final kbps = value['kbps'];
    final reciter = value['reciter'];
    return QuranPlaylist(
      id: id,
      name: clean,
      entries: entries,
      reciterId: reciter is String && reciter.isNotEmpty ? reciter : null,
      quality: QuranAudioQuality.values
          .where((q) => q.kbps == kbps)
          .firstOrNull,
      listening: QuranPlaylistListening.fromMap(value['listen']),
      createdAt: _date(value['created']),
      updatedAt: _date(value['updated']),
    );
  }
}

/// The saved format's version. Bump it (and read the old one) when the
/// format changes.
const quranPlaylistsVersion = 1;

/// The playlists as stored: `{"v": 1, "playlists": [...]}`.
String quranPlaylistsToJson(List<QuranPlaylist> list) => jsonEncode({
  'v': quranPlaylistsVersion,
  'playlists': [for (final p in list) p.toJson()],
});

/// What was read: the playlists, and whether a newer app wrote them (then
/// nothing is written back).
typedef QuranPlaylistsRead = ({List<QuranPlaylist> playlists, bool newer});

/// Reads the saved playlists. Broken data reads as none, a broken
/// playlist or entry is skipped, and duplicate ids keep the first.
QuranPlaylistsRead quranPlaylistsFromJson(String? raw, {QuranData? data}) {
  if (raw == null || raw.isEmpty) return (playlists: const [], newer: false);
  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return (playlists: const [], newer: false);
  }
  if (decoded is! Map) return (playlists: const [], newer: false);
  final v = _int(decoded['v']) ?? 0;
  final list = decoded['playlists'];
  final seen = <String>{};
  final playlists = <QuranPlaylist>[
    if (list is List)
      for (final p in list)
        if (QuranPlaylist.fromMap(p, data: data) case final playlist?)
          if (seen.add(playlist.id)) playlist,
  ];
  return (playlists: playlists, newer: v > quranPlaylistsVersion);
}

/// The name as kept: trimmed, inner spaces folded, at most
/// [quranPlaylistNameMax] characters.
String quranPlaylistCleanName(String name) {
  final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
  final runes = clean.runes.toList();
  return runes.length > quranPlaylistNameMax
      ? String.fromCharCodes(runes.take(quranPlaylistNameMax))
      : clean;
}

String quranPlaylistNameKey(String name) =>
    quranPlaylistCleanName(name).toLowerCase();

bool quranPlaylistNameTaken(
  List<QuranPlaylist> list,
  String name, {
  String? exceptId,
}) {
  final key = quranPlaylistNameKey(name);
  return list.any(
    (p) => p.id != exceptId && quranPlaylistNameKey(p.name) == key,
  );
}

/// A free name for a copy: "নাম (2)", "নাম (3)", ... within the limit.
String quranPlaylistCopyName(List<QuranPlaylist> list, String name) {
  for (var n = 2; ; n++) {
    final suffix = ' ($n)';
    final base = quranPlaylistCleanName(name);
    final room = quranPlaylistNameMax - suffix.length;
    final runes = base.runes.toList();
    final head = runes.length > room
        ? String.fromCharCodes(runes.take(room)).trimRight()
        : base;
    final candidate = '$head$suffix';
    if (!quranPlaylistNameTaken(list, candidate)) return candidate;
  }
}

int? _int(Object? v) => v is int ? v : (v is num ? v.toInt() : null);

DateTime _date(Object? v) =>
    (v is String ? DateTime.tryParse(v) : null) ??
    DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
