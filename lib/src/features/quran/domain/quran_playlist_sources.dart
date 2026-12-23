import 'quran_collections.dart';
import 'quran_models.dart';
import 'quran_playlist.dart';

/// Playlist Phase 03 (docs/notes/quran-playlist.md): the ayahs to take
/// from a collection or from bookmarks, checked, in the right order. Only
/// Quran references are taken: never a bookmark's label, a note or a
/// collection's name.

/// Why a chosen ayah was left out.
enum QuranPlaylistSkipReason {
  /// Not an ayah of the Quran.
  invalid,

  /// No longer in the collection or bookmarks it was chosen from.
  missing,

  /// Chosen twice in one selection; taken once.
  duplicate,
}

/// What was taken from a source, and what was left out and why.
class QuranPlaylistPick {
  const QuranPlaylistPick({required this.refs, this.excluded = const []});

  /// In the order they will play.
  final List<QuranRef> refs;
  final List<({QuranRef ref, QuranPlaylistSkipReason reason})> excluded;

  bool get isEmpty => refs.isEmpty;

  /// One entry per ayah.
  List<QuranPlaylistTarget> get targets => [
    for (final r in refs) QuranPlaylistTarget.ayah(r),
  ];
}

/// [wanted] checked against [inSource] and the Quran, in [wanted]'s own
/// order.
QuranPlaylistPick quranPlaylistPick(
  List<QuranRef> wanted, {
  required Set<QuranRef> inSource,
  required QuranData data,
}) {
  final seen = <QuranRef>{};
  final refs = <QuranRef>[];
  final excluded = <({QuranRef ref, QuranPlaylistSkipReason reason})>[];
  for (final r in wanted) {
    if (!data.isValid(r)) {
      excluded.add((ref: r, reason: QuranPlaylistSkipReason.invalid));
    } else if (!inSource.contains(r)) {
      excluded.add((ref: r, reason: QuranPlaylistSkipReason.missing));
    } else if (!seen.add(r)) {
      excluded.add((ref: r, reason: QuranPlaylistSkipReason.duplicate));
    } else {
      refs.add(r);
    }
  }
  return QuranPlaylistPick(refs: refs, excluded: excluded);
}

/// A collection's ayahs as its page shows them ([sort], newest first by
/// default, as the page opens), or only [only] of them, still in that
/// order.
QuranPlaylistPick quranCollectionPick(
  QuranCollection collection,
  QuranData data, {
  QuranSavedSort sort = QuranSavedSort.newest,
  Set<QuranRef>? only,
}) {
  final shown = [
    for (final i in sortQuranSaved(
      collection.items,
      sort,
      refOf: (i) => i.ref,
      savedAt: (i) => i.addedAt,
    ))
      i.ref,
  ];
  final pick = quranPlaylistPick(
    [
      for (final r in shown)
        if (only == null || only.contains(r)) r,
    ],
    inSource: shown.toSet(),
    data: data,
  );
  if (only == null) return pick;
  // Chosen but no longer in the collection.
  return QuranPlaylistPick(
    refs: pick.refs,
    excluded: [
      ...pick.excluded,
      for (final r in only)
        if (!shown.contains(r))
          (ref: r, reason: QuranPlaylistSkipReason.missing),
    ],
  );
}

/// A passing, never saved playlist for playing [pick] directly: one
/// entry per ayah, with ids fixed by position.
QuranPlaylist quranTransientPlaylist(String id, QuranPlaylistPick pick) {
  final at = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  return QuranPlaylist(
    id: id,
    name: '',
    createdAt: at,
    updatedAt: at,
    entries: [
      for (final (i, r) in pick.refs.indexed)
        QuranPlaylistEntry.ayah(id: '$id#$i', ayah: r, addedAt: at),
    ],
  );
}
