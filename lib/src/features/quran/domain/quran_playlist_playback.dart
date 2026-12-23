import 'quran_audio.dart';
import 'quran_models.dart';
import 'quran_playlist.dart';

/// Playlist Phase 02 (docs/notes/quran-playlist.md): a playlist turned
/// into one plan for the app's one player, and where playback stands in
/// it. Pure; the player and the screens use it.

/// The plan for [playlist] in one recording: every entry planned as its
/// own range (so each keeps the usual bismillah rules and no ayah between
/// entries is played), joined in the playlist's order, repeats included.
/// The plan holds a fixed copy of the playlist ([QuranAudioPlan.queue]).
QuranAudioPlan planQuranPlaylist({
  required QuranData data,
  required QuranPlaylist playlist,
  required String reciterId,
  required QuranAudioQuality quality,
  List<QuranAudioSource> sources = quranAudioSources,
  bool withBismillah = true,
  QuranAudioQueueSource source = QuranAudioQueueSource.playlist,
}) {
  final parts = <QuranAudioPlan>[];
  final entries = <QuranAudioQueueEntry>[];
  var clip = 0;
  for (final e in playlist.entries) {
    if (!e.isValidIn(data)) {
      return QuranAudioPlan.joined(const [], queue: _emptyQueue(playlist));
    }
    final range = e.rangeIn(data);
    final part = planQuranAudio(
      data: data,
      start: range.start,
      end: range.end,
      reciterId: reciterId,
      quality: quality,
      sources: sources,
      withBismillah: withBismillah,
    );
    if (!part.isValid) {
      return QuranAudioPlan.joined([part], queue: _emptyQueue(playlist));
    }
    parts.add(part);
    entries.add(
      QuranAudioQueueEntry(
        id: e.id,
        range: range,
        firstClip: clip,
        clipCount: part.clips.length,
        ayahCount: part.ayahCount,
      ),
    );
    clip += part.clips.length;
  }
  return QuranAudioPlan.joined(
    parts,
    queue: QuranAudioQueue(
      playlistId: playlist.id,
      name: source.isTransient ? '' : playlist.name,
      entries: entries,
      source: source,
      // A passing copy (a collection or bookmarks) has no settings.
      options: source.isTransient ? null : playlist.listening?.optionsWith(1.0),
      ownSpeed: playlist.listening?.speed != null,
    ),
  );
}

QuranAudioQueue _emptyQueue(QuranPlaylist p) =>
    QuranAudioQueue(playlistId: p.id, name: p.name, entries: const []);

/// The recording a playlist plays in: its own reciter and quality when it
/// has them and they still exist, else the listener's usual choice. A
/// quality the reciter does not have becomes one it has; the reciter is
/// never swapped for another inside a playlist.
({String reciterId, QuranAudioQuality quality}) quranPlaylistRecording(
  QuranPlaylist playlist, {
  required String usualReciterId,
  required QuranAudioQuality usualQuality,
  required List<QuranAudioQuality> Function(String reciterId) qualitiesFor,
}) {
  final own =
      playlist.reciterId != null &&
      quranReciterById(playlist.reciterId!) != null;
  final reciterId = own ? playlist.reciterId! : usualReciterId;
  final wanted = (own ? playlist.quality : null) ?? usualQuality;
  final have = qualitiesFor(reciterId);
  final quality = have.contains(wanted)
      ? wanted
      : (have.isEmpty ? wanted : have.first);
  return (reciterId: reciterId, quality: quality);
}

/// Where playback stands in a playlist. Every number is about
/// occurrences: an entry repeated on purpose, or an ayah in two entries,
/// counts each time, by its clip, never by its Quran reference.
class QuranPlaylistProgress {
  const QuranPlaylistProgress({
    required this.queue,
    required this.entryIndex,
    required this.clip,
    required this.ayahInEntry,
    required this.ayahOccurrence,
    required this.heardAyahs,
    required this.skippedAyahs,
  });

  final QuranAudioQueue queue;

  /// The entry playing (its place in the playlist, from 0).
  final int entryIndex;

  /// The clip playing in the joined plan.
  final int clip;

  /// Which ayah of the entry plays (from 1), or null on a bismillah.
  final int? ayahInEntry;

  /// Which ayah occurrence of the whole playlist plays (from 1), or null
  /// on a bismillah.
  final int? ayahOccurrence;

  /// Ayah occurrences recited to the end (a skipped one never counts).
  final int heardAyahs;

  /// Ayah occurrences left out after an error.
  final int skippedAyahs;

  QuranAudioQueueEntry get entry => queue.entries[entryIndex];
  String get entryId => entry.id;
  int get entryCount => queue.entries.length;
  int get ayahCount => queue.ayahCount;
  bool get isFirstEntry => entryIndex == 0;
  bool get isLastEntry => entryIndex == queue.entries.length - 1;
}

/// [plan]'s playlist progress at [clip], or null for a plan that is not
/// a playlist.
QuranPlaylistProgress? quranPlaylistProgressOf(
  QuranAudioPlan? plan, {
  required int clip,
  Set<int> heard = const {},
  Set<int> skipped = const {},
}) {
  final queue = plan?.queue;
  if (plan == null || queue == null || queue.entries.isEmpty) return null;
  final at = clip.clamp(0, plan.clips.length - 1);
  final entryIndex = queue.entryAt(at);
  final entry = queue.entries[entryIndex];
  int? inEntry;
  int? overall;
  if (!plan.clips[at].isBismillah) {
    var n = 0;
    for (var i = entry.firstClip; i <= at; i++) {
      if (!plan.clips[i].isBismillah) n++;
    }
    inEntry = n;
    var before = 0;
    for (var e = 0; e < entryIndex; e++) {
      before += queue.entries[e].ayahCount;
    }
    overall = before + n;
  }
  int count(Set<int> clips) => clips
      .where(
        (c) => c >= 0 && c < plan.clips.length && !plan.clips[c].isBismillah,
      )
      .length;
  return QuranPlaylistProgress(
    queue: queue,
    entryIndex: entryIndex,
    clip: at,
    ayahInEntry: inEntry,
    ayahOccurrence: overall,
    heardAyahs: count(heard.difference(skipped)),
    skippedAyahs: count(skipped),
  );
}

/// The clip to start at for [ayah] inside the entry at [entryIndex] (its
/// bismillah when it has one), or null when the entry does not hold it.
int? quranPlaylistClipOf(QuranAudioPlan plan, int entryIndex, QuranRef ayah) {
  final queue = plan.queue;
  if (queue == null || entryIndex < 0 || entryIndex >= queue.entries.length) {
    return null;
  }
  final e = queue.entries[entryIndex];
  for (var i = e.firstClip; i < e.endClip; i++) {
    if (plan.clips[i].ref == ayah) return i;
  }
  return null;
}

/// The same place in another plan of the same playlist (another
/// recording, where the bismillah clips can differ): the same entry, the
/// same ayah, on the bismillah only if both have it there.
int quranPlaylistSamePlace(QuranAudioPlan from, int clip, QuranAudioPlan to) {
  final a = from.queue, b = to.queue;
  if (a == null || b == null || b.entries.isEmpty || from.clips.isEmpty) {
    return 0;
  }
  final at = clip.clamp(0, from.clips.length - 1);
  final entry = a.entryAt(at).clamp(0, b.entries.length - 1);
  final c = from.clips[at];
  final target = b.entries[entry];
  int? ayahClip;
  for (var i = target.firstClip; i < target.endClip; i++) {
    if (to.clips[i].ref != c.ref) continue;
    if (to.clips[i].isBismillah == c.isBismillah) return i;
    if (!to.clips[i].isBismillah) ayahClip ??= i;
  }
  return ayahClip ?? target.firstClip;
}
