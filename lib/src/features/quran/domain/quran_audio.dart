/// Quran recitation audio, Phase 0 (docs/notes/quran-audio-phase0.md).
///
/// Pure Dart: which reciters exist, where their files live (audio
/// sources), and how a [QuranRange] turns into an ordered list of clips to
/// play. The player itself is in `data/quran_audio_player.dart`.
///
/// Two kinds of source are planned:
/// * per-ayah: one file per ayah (EveryAyah, Islamic Network CDN). A range
///   is a playlist of whole files, so it starts exactly at the first ayah
///   and ends exactly after the last one.
/// * surah + timings (later): one file per surah and the start/end time of
///   each ayah. A range is then clips of that file ([QuranAudioClip.start],
///   [QuranAudioClip.end]); nothing here needs to change for it.
///
/// Listening is never logged anywhere (no reading log, stats, streaks or
/// points): this file only builds play lists.
library;

import 'quran_audio_playback.dart';
import 'quran_models.dart';

enum QuranAudioQuality {
  kbps64(64),
  kbps128(128);

  const QuranAudioQuality(this.kbps);
  final int kbps;
}

enum QuranAudioSourceKind { perAyah, surahWithTimings }

/// How a recording gives the bismillah at the start of a surah (not 1, 9).
enum QuranBismillahMode {
  /// A separate file per surah (EveryAyah `SSS000.mp3`), seen in the
  /// folder listing: play it before ayah 1.
  separateFile,

  /// The source has no separate bismillah file. Whether ayah 1 holds it
  /// is not known, so nothing is added and the screen says so.
  noSeparateFile,

  /// Not checked yet for this recording: nothing is added, and the screen
  /// asks for a listening check. Never guessed.
  unverified,
}

class QuranReciter {
  const QuranReciter({
    required this.id,
    required this.nameBn,
    required this.nameEn,
    required this.edition,
  });

  final String id;

  /// The recording, the same on every source that serves it; part of a
  /// downloaded file's identity (reciter + edition + quality + ayah).
  final String edition;
  final String nameBn;
  final String nameEn;
}

const quranReciterAlafasy = QuranReciter(
  id: 'alafasy',
  edition: 'murattal-everyayah',
  nameBn: 'মিশারি রাশিদ আল-আফাসি',
  nameEn: 'Mishary Rashid Alafasy',
);

const quranReciterHusary = QuranReciter(
  id: 'husary',
  edition: 'murattal-everyayah',
  nameBn: 'মাহমুদ খলিল আল-হুসারি (মুরাত্তাল)',
  nameEn: 'Mahmoud Khalil Al-Husary (Murattal)',
);

/// Reciters of the Phase 0 test page. Alafasy is the one the owner chose
/// first; Husary is here to show that bismillah handling differs between
/// recordings.
const quranAudioReciters = [quranReciterAlafasy, quranReciterHusary];

QuranReciter? quranReciterById(String id) {
  for (final r in quranAudioReciters) {
    if (r.id == id) return r;
  }
  return null;
}

/// Where a reciter's files are. One reciter can have several sources; the
/// player tries them in order (the first is the main one, the rest are
/// fallbacks for the same recording).
abstract class QuranAudioSource {
  const QuranAudioSource();

  String get id;

  /// Shown on the test page and in the credits ("EveryAyah.com").
  String get label;

  QuranAudioSourceKind get kind;

  bool supports(String reciterId, QuranAudioQuality quality);

  /// The file of one ayah. [globalNumber] is 1 (1:1) to 6236 (114:6).
  Uri? ayahUrl(
    String reciterId,
    QuranAudioQuality quality,
    QuranRef ref,
    int globalNumber,
  );

  QuranBismillahMode bismillahMode(String reciterId);

  /// The separate bismillah file before ayah 1 of [surah], when
  /// [bismillahMode] is [QuranBismillahMode.separateFile].
  Uri? bismillahUrl(String reciterId, QuranAudioQuality quality, int surah);
}

String _pad3(int n) => n.toString().padLeft(3, '0');

/// everyayah.com: `data/<folder>/SSSAAA.mp3`, one file per ayah. Folder
/// names from its recitations page (read 2026-12-21).
class EveryAyahSource extends QuranAudioSource {
  const EveryAyahSource();

  static const base = 'https://everyayah.com/data';

  static const folders = <String, Map<QuranAudioQuality, String>>{
    'alafasy': {
      QuranAudioQuality.kbps64: 'Alafasy_64kbps',
      QuranAudioQuality.kbps128: 'Alafasy_128kbps',
    },
    'husary': {
      QuranAudioQuality.kbps64: 'Husary_64kbps',
      QuranAudioQuality.kbps128: 'Husary_128kbps',
    },
  };

  @override
  String get id => 'everyayah';

  @override
  String get label => 'EveryAyah.com';

  @override
  QuranAudioSourceKind get kind => QuranAudioSourceKind.perAyah;

  @override
  bool supports(String reciterId, QuranAudioQuality quality) =>
      folders[reciterId]?[quality] != null;

  @override
  Uri? ayahUrl(
    String reciterId,
    QuranAudioQuality quality,
    QuranRef ref,
    int globalNumber,
  ) {
    final folder = folders[reciterId]?[quality];
    if (folder == null) return null;
    return Uri.parse('$base/$folder/${_pad3(ref.surah)}${_pad3(ref.ayah)}.mp3');
  }

  /// The bismillah before a surah is the reciter's own Al-Fatihah 1:1
  /// (`001001.mp3`), as is usual with EveryAyah's per-ayah files, which
  /// start each surah's ayah 1 without it. The `SSS000.mp3` files were used
  /// first, but they exist only for surahs 2-19 and failed to play on the
  /// phone (test 2026-12-22), so they are not used.
  @override
  QuranBismillahMode bismillahMode(String reciterId) =>
      QuranBismillahMode.separateFile;

  @override
  Uri? bismillahUrl(String reciterId, QuranAudioQuality quality, int surah) {
    if (surah == 1 || surah == 9) return null;
    final folder = folders[reciterId]?[quality];
    if (folder == null) return null;
    return Uri.parse('$base/$folder/001001.mp3');
  }
}

/// Islamic Network's CDN (behind api.alquran.cloud): the same EveryAyah
/// recordings (its credits page says so), addressed by the global ayah
/// number 1-6236. Used only as a fallback. Its bismillah is 1:1, as for
/// EveryAyah; it has no separate bismillah
/// files.
class IslamicNetworkSource extends QuranAudioSource {
  const IslamicNetworkSource();

  static const base = 'https://cdn.islamic.network/quran/audio';

  static const editions = {'alafasy': 'ar.alafasy'};

  @override
  String get id => 'islamic-network';

  @override
  String get label => 'Islamic Network (alquran.cloud)';

  @override
  QuranAudioSourceKind get kind => QuranAudioSourceKind.perAyah;

  @override
  bool supports(String reciterId, QuranAudioQuality quality) =>
      editions.containsKey(reciterId);

  @override
  Uri? ayahUrl(
    String reciterId,
    QuranAudioQuality quality,
    QuranRef ref,
    int globalNumber,
  ) {
    final edition = editions[reciterId];
    if (edition == null) return null;
    return Uri.parse('$base/${quality.kbps}/$edition/$globalNumber.mp3');
  }

  /// The same recording's 1:1 (global number 1), as for EveryAyah.
  @override
  QuranBismillahMode bismillahMode(String reciterId) =>
      QuranBismillahMode.separateFile;

  @override
  Uri? bismillahUrl(String reciterId, QuranAudioQuality quality, int surah) {
    if (surah == 1 || surah == 9) return null;
    final edition = editions[reciterId];
    if (edition == null) return null;
    return Uri.parse('$base/${quality.kbps}/$edition/1.mp3');
  }
}

/// Sources in the order the player tries them.
const quranAudioSources = <QuranAudioSource>[
  EveryAyahSource(),
  IslamicNetworkSource(),
];

/// Start and end of one ayah inside a surah file (for later surah sources).
class QuranAyahTiming {
  const QuranAyahTiming(this.ref, this.start, this.end);

  final QuranRef ref;
  final Duration start;
  final Duration end;
}

/// One thing the player plays: an ayah (or a surah's bismillah), with the
/// addresses to try in order. [start]/[end] clip a longer file (surah
/// sources); null plays the whole file.
class QuranAudioClip {
  const QuranAudioClip({
    required this.ref,
    required this.candidates,
    this.isBismillah = false,
    this.start,
    this.end,
  });

  /// The ayah; for a bismillah clip, ayah 1 of the surah it comes before.
  final QuranRef ref;
  final bool isBismillah;
  final List<QuranAudioCandidate> candidates;
  final Duration? start;
  final Duration? end;

  @override
  String toString() => isBismillah ? 'bismillah($ref)' : '$ref';
}

class QuranAudioCandidate {
  const QuranAudioCandidate(this.sourceId, this.url, {this.cacheFile});

  /// A source id, or [downloadSourceId] / [cacheSourceId] for a file
  /// already on the phone.
  final String sourceId;
  final Uri url;

  /// Where a streamed file is kept as temporary cache while it plays
  /// (null: no caching).
  final String? cacheFile;

  static const downloadSourceId = 'download';
  static const cacheSourceId = 'cache';

  bool get isLocal => sourceId == downloadSourceId || sourceId == cacheSourceId;
}

/// Something the test page shows about how the range will play.
enum QuranAudioNoteKind {
  /// Surah 1: the bismillah is ayah 1 itself.
  fatihaBismillahIsAyah1,

  /// Surah 9 has no bismillah.
  tawbahNoBismillah,

  /// A separate bismillah file is played before ayah 1.
  bismillahFileAdded,

  /// The recording's bismillah handling is not known; nothing added.
  bismillahUnverified,

  /// The listener turned the bismillah before a surah off.
  bismillahOff,

  /// A fallback source has no separate bismillah file.
  bismillahNotInFallback,
}

class QuranAudioNote {
  const QuranAudioNote(this.kind, this.surah);

  final QuranAudioNoteKind kind;
  final int surah;

  @override
  bool operator ==(Object other) =>
      other is QuranAudioNote && other.kind == kind && other.surah == surah;

  @override
  int get hashCode => Object.hash(kind, surah);

  @override
  String toString() => '${kind.name}($surah)';
}

enum QuranAudioPlanError {
  /// Surah not 1-114, or an ayah outside its surah.
  invalidAyah,

  /// The first ayah comes after the last.
  startAfterEnd,

  /// No source has this reciter at this quality.
  noSource,

  /// A playlist with no entries: nothing to play.
  empty,
}

/// One entry of a playlist as it plays (Playlist Phase 02): which clips of
/// the joined plan are this entry's. The same ayah can be in two entries;
/// each has its own clips, so they are played and counted apart.
class QuranAudioQueueEntry {
  const QuranAudioQueueEntry({
    required this.id,
    required this.range,
    required this.firstClip,
    required this.clipCount,
    required this.ayahCount,
  });

  /// The playlist entry's id.
  final String id;

  /// The ayahs it plays.
  final QuranRange range;

  /// Its first clip in the joined plan (a bismillah if one is added).
  final int firstClip;
  final int clipCount;

  /// Its ayahs (a bismillah is not counted).
  final int ayahCount;

  int get endClip => firstClip + clipCount;

  bool holds(int clip) => clip >= firstClip && clip < endClip;
}

/// Where a joined plan's entries came from (Playlist Phase 03).
enum QuranAudioQueueSource {
  /// A saved playlist; it stops when that playlist is deleted.
  playlist,

  /// A collection played directly: a passing copy, never saved.
  collection,

  /// Bookmarks played directly: a passing copy, never saved.
  bookmarks;

  /// Not saved anywhere: never stopped for missing from the saved
  /// playlists.
  bool get isTransient => this != playlist;
}

/// The playlist a joined plan was built from: a fixed copy taken when it
/// started, so editing the saved playlist never changes what plays.
class QuranAudioQueue {
  const QuranAudioQueue({
    required this.playlistId,
    required this.name,
    required this.entries,
    this.source = QuranAudioQueueSource.playlist,
    this.options,
    this.ownSpeed = false,
  });

  /// The playlist's own listening settings (Phase 05), used while it
  /// plays in place of the player's options; null plays it with the
  /// player's options, once (the Phase 02 way). With [options] the
  /// playlist is played [QuranPlaybackOptions.rangePlays] times.
  final QuranPlaybackOptions? options;

  /// [options] has the playlist's own speed; else the listener's speed is
  /// kept.
  final bool ownSpeed;

  /// The saved playlist's id; for a passing copy, the collection's id or
  /// a fixed word, never looked up in the saved playlists.
  final String playlistId;

  /// The saved playlist's name; empty for a passing copy (a collection's
  /// name is never put on the lock screen).
  final String name;
  final List<QuranAudioQueueEntry> entries;
  final QuranAudioQueueSource source;

  /// Every ayah occurrence (repeats each time, no bismillah).
  int get ayahCount => entries.fold(0, (n, e) => n + e.ayahCount);

  /// The entry (its place in [entries]) that [clip] belongs to.
  int entryAt(int clip) {
    var lo = 0, hi = entries.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (entries[mid].firstClip <= clip) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }
}

/// A range ready to play, or why it can't be.
class QuranAudioPlan {
  const QuranAudioPlan._({
    this.range,
    this.reciterId = '',
    this.quality = QuranAudioQuality.kbps64,
    this.clips = const [],
    this.notes = const [],
    this.error,
    this.withBismillah = true,
    this.queue,
  });

  /// Entries played one after another (Playlist Phase 02): each entry is
  /// planned as its own range, with the usual bismillah rules, and the
  /// clips are joined in the playlist's order. [range] is null: the
  /// ayahs between entries are never played. All parts must be one
  /// recording (never mixed).
  factory QuranAudioPlan.joined(
    List<QuranAudioPlan> parts, {
    required QuranAudioQueue queue,
  }) {
    if (parts.isEmpty) {
      return const QuranAudioPlan._(error: QuranAudioPlanError.empty);
    }
    for (final p in parts) {
      if (!p.isValid) return QuranAudioPlan._(error: p.error);
    }
    final first = parts.first;
    assert(
      parts.every(
        (p) => p.reciterId == first.reciterId && p.quality == first.quality,
      ),
      'a playlist plays in one recording',
    );
    return QuranAudioPlan._(
      reciterId: first.reciterId,
      quality: first.quality,
      clips: [for (final p in parts) ...p.clips],
      notes: {for (final p in parts) ...p.notes}.toList(),
      withBismillah: first.withBismillah,
      queue: queue,
    );
  }

  final QuranRange? range;

  /// The playlist this plan plays, or null for one range.
  final QuranAudioQueue? queue;

  bool get isPlaylist => queue != null;
  final String reciterId;
  final QuranAudioQuality quality;
  final List<QuranAudioClip> clips;
  final List<QuranAudioNote> notes;
  final QuranAudioPlanError? error;

  /// Whether a surah started at ayah 1 begins with the bismillah.
  final bool withBismillah;

  bool get isValid => error == null;

  /// The same plan with other addresses per clip (files on the phone).
  QuranAudioPlan withClips(List<QuranAudioClip> clips) => QuranAudioPlan._(
    range: range,
    reciterId: reciterId,
    quality: quality,
    clips: clips,
    notes: notes,
    error: error,
    withBismillah: withBismillah,
    queue: queue,
  );

  /// How many ayahs the range has (the bismillah is not counted).
  int get ayahCount => clips.where((c) => !c.isBismillah).length;

  /// Which ayah of the range [clip] is (1-based), or null for a
  /// bismillah, which is never counted as an ayah.
  int? ayahNumberAt(int clip) {
    if (clip < 0 || clip >= clips.length || clips[clip].isBismillah) {
      return null;
    }
    var n = 0;
    for (var i = 0; i <= clip; i++) {
      if (!clips[i].isBismillah) n++;
    }
    return n;
  }

  /// Index of the first clip of [ref] (its bismillah if one is added).
  int? firstClipOf(QuranRef ref) {
    for (var i = 0; i < clips.length; i++) {
      if (clips[i].ref == ref) return i;
    }
    return null;
  }
}

/// Builds the clips for [start]..[end] (both included; may cross surahs).
/// The range is never swapped or clamped: a wrong one is an error, so
/// playback always starts at the ayah the person picked.
QuranAudioPlan planQuranAudio({
  required QuranData data,
  required QuranRef start,
  required QuranRef end,
  required String reciterId,
  required QuranAudioQuality quality,
  List<QuranAudioSource> sources = quranAudioSources,
  bool withBismillah = true,
}) {
  if (!data.isValid(start) || !data.isValid(end)) {
    return const QuranAudioPlan._(error: QuranAudioPlanError.invalidAyah);
  }
  if (start.compareTo(end) > 0) {
    return const QuranAudioPlan._(error: QuranAudioPlanError.startAfterEnd);
  }
  final usable = [
    for (final s in sources)
      if (s.supports(reciterId, quality)) s,
  ];
  if (usable.isEmpty) {
    return const QuranAudioPlan._(error: QuranAudioPlanError.noSource);
  }
  final main = usable.first;

  final clips = <QuranAudioClip>[];
  final notes = <QuranAudioNote>[];
  final first = data.indexOf(start);
  final last = data.indexOf(end);
  for (var i = first; i <= last; i++) {
    final ref = data.refAt(i);
    if (ref.ayah == 1) {
      if (ref.surah == 1) {
        notes.add(
          const QuranAudioNote(QuranAudioNoteKind.fatihaBismillahIsAyah1, 1),
        );
      } else if (ref.surah == 9) {
        notes.add(
          const QuranAudioNote(QuranAudioNoteKind.tawbahNoBismillah, 9),
        );
      } else if (!withBismillah) {
        notes.add(QuranAudioNote(QuranAudioNoteKind.bismillahOff, ref.surah));
      } else {
        switch (main.bismillahMode(reciterId)) {
          case QuranBismillahMode.separateFile:
            final candidates = [
              for (final s in usable)
                if (s.bismillahUrl(reciterId, quality, ref.surah)
                    case final url?)
                  QuranAudioCandidate(s.id, url),
            ];
            clips.add(
              QuranAudioClip(
                ref: ref,
                isBismillah: true,
                candidates: candidates,
              ),
            );
            notes.add(
              QuranAudioNote(QuranAudioNoteKind.bismillahFileAdded, ref.surah),
            );
            if (candidates.length < usable.length) {
              notes.add(
                QuranAudioNote(
                  QuranAudioNoteKind.bismillahNotInFallback,
                  ref.surah,
                ),
              );
            }
          case QuranBismillahMode.noSeparateFile:
          case QuranBismillahMode.unverified:
            notes.add(
              QuranAudioNote(QuranAudioNoteKind.bismillahUnverified, ref.surah),
            );
        }
      }
    }
    clips.add(
      QuranAudioClip(
        ref: ref,
        candidates: [
          for (final s in usable)
            if (s.ayahUrl(reciterId, quality, ref, i + 1) case final url?)
              QuranAudioCandidate(s.id, url),
        ],
      ),
    );
  }
  return QuranAudioPlan._(
    range: QuranRange(start, end),
    reciterId: reciterId,
    quality: quality,
    clips: clips,
    notes: notes,
    withBismillah: withBismillah,
  );
}
