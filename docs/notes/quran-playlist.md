# Quran audio playlists

The owner's plan (2026-12-23): as with the audio engine, the core logic comes first and the screens' design last. One phase at a time; only Phase 01 is built so far.

## Roadmap

| Phase | Work | State |
|---|---|---|
| 01 | Playlist data model and management | Built (`feat/quran-playlist-foundation`) |
| 02 | Multi-range audio playback engine | Not started |
| 03 | Bookmark and collection integration | Not started |
| 04 | Playlist offline download | Not started |
| 05 | Resume, repeat and reminder | Not started |
| 06 | Production UI/UX design | Not started |

Phase 02, the owner's words: in one playlist, finish all of Al-Mulk, then go straight to Baqarah 255, then 285–286, then Ikhlas, and so on, playing on without a mistake, with background, lock screen and offline playback.

### Bookmark, collection and playlist

| Feature | Purpose |
|---|---|
| Bookmark | Save an ayah |
| Collection | Arrange ayahs by topic |
| Playlist | Listen to recitation in a set order |

A collection can be listened to directly; making a separate playlist is never required.

### The owner's example playlist: "ঘুমানোর আগে" (before sleeping)

| # | Surah | Ayahs |
|---|---|---|
| 1 | Al-Mulk | whole |
| 2 | Al-Baqarah | 255 |
| 3 | Al-Baqarah | 285–286 |
| 4 | Al-Ikhlas | whole |
| 5 | Al-Falaq | whole |
| 6 | An-Nas | whole |

48 ayahs in all. The developer page has a button that makes it.

## Phase 01 spec (owner's prompt, in short)

The full prompt is kept in the project's spec folder (`quran-specs/audio-playlist/phase-01.md`).

1. **Model:** stable playlist id, name, ordered entries, optional reciter and quality, created and updated times. Entries: whole surah, one ayah, inclusive range; each has a stable id. Reuse `QuranRef` and `QuranRange`; store references, never text or audio.
2. **Management:** create, rename, delete, duplicate; add ayah, surah or range; remove, reorder, edit, clear. Entries from several surahs in one playlist. Repeats on purpose are allowed; one tap sent twice must not add twice.
3. **Validation:** references checked against the Quran data; reversed or invalid ranges refused; exact order kept; names checked; empty playlists fine; entry and ayah totals, repeats counted; broken saved data handled.
4. **Persistence:** existing storage, offline first, survives restarts, per account, versioned format, no new database, bookmarks and collections untouched; deleting a playlist never deletes downloads, bookmarks or collections.
5. **Later, not now:** multi-range playback, resume, repeat, collection listening, offline downloads, reminders.
6. **Developer test page:** minimal, temporary, hidden in release builds, follows the app theme.
7. **Tests:** CRUD, persistence, multi-surah, boundaries, reorder, repeats, independent duplicates, broken saved data, no Quran regressions. No change to audio playback, alarms, statistics or leaderboard.

## What Phase 01 built

- `domain/quran_playlist.dart`
  - `QuranPlaylist`: `id`, `name`, `entries`, `reciterId?`, `quality?`, `createdAt`, `updatedAt`. Also `entryCount`, `ayahCountIn(data)` (repeats count every time) and `rangesIn(data)`, the ordered list Phase 02 will play.
  - `QuranPlaylistEntry`: `id`, `kind` (`surah` / `ayah` / `range`), `start`, `end`, `addedAt`, `requestId?`. A whole surah stores only the surah number; its last ayah comes from the Quran data.
  - `QuranPlaylistTarget`: what an entry points at, used to add or edit one.
  - Format: `{"v": 1, "playlists": [...]}`. Entries are `{id, k, s, a?, s2?, a2?, at, rq?}`.
- `data/quran_playlist_store.dart`
  - `QuranPlaylistStore`, with `quranPlaylistStoreProvider` and `quranPlaylistsProvider`.
  - It keeps everything in one app setting, `quran.audio_playlists`, through `SettingsRepository`, the same as `quran.bookmarks` and `quran.collections`. That makes it offline first and tied to the signed-in account, synced like them, with no new database.
- `presentation/quran_playlist_test_screen.dart`: the developer page, opened from a "প্লেলিস্ট (ডেভ পরীক্ষা)" button on the downloads page.

### Rules

- **Names** are trimmed, with inner spaces folded and at most 50 characters. An empty name is refused, and so is a name another playlist has (case ignored).
  - A copy is named "name (2)", "(3)" and so on, always within 50 characters, and goes right after the original.
- **Duplicate** gives the playlist and every entry new ids, so the two never affect each other. The double-tap guard (`requestId`) is not copied.
- **References** are checked when added, edited and loaded. A surah must be 1–114 and an ayah inside its surah. A range must have both ends valid and run forwards; it may cross surahs.
- **Repeats** of the same reference on purpose are separate entries.
  - Accidental double submissions are prevented by `requestId`. The caller gives one id per submission (the developer page uses one per dialog), and a second submission with that id adds nothing and returns the first entry.
- **Changes** run one at a time. Each one reads, checks and writes, so quick taps never overwrite each other.
- **Broken saved data:**
  - If it isn't JSON, or has the wrong shape, it reads as no playlists.
  - A bad playlist or entry is skipped, and so is a repeated id. The rest is kept, and the next change writes the cleaned list.
  - Data with a higher `v` (written by a newer app) is read but never rewritten. Changes are refused with `newerData`.
- **Reciter and quality** must be a reciter the app has and a quality it really serves; null means the listener's usual choice. At play time (Phase 02) a reciter later removed should fall back like `QuranAudioChoice.checked`.
- **Deleting or clearing** touches only the playlist's own setting: no audio file, bookmark or collection.
- Errors come back as `QuranPlaylistException` with a `QuranPlaylistError`: `emptyName`, `nameTaken`, `notFound`, `invalidReference`, `invalidPosition`, `unknownAudio` or `newerData`.

### Developer page

- **When it shows:** only when `!kReleaseMode` (debug and profile builds), or in a release build made with `--dart-define=QURAN_DEV_TOOLS=true`. A normal release build never shows the button.
- **Words:** kept on the page in both languages, like the Phase 0 audio test page. They go into the ARB files with the production screens (Phase 06).
- **Ayahs and ranges** are typed as `67`, `2:255`, `2:285-286` or `2:285-3:5`; Bangla digits work too. A surah can also be picked from the surah picker.
- **Reordering:** drag the handle on the right.
- **No playback yet.**

### Not built yet (later phases)

- Playing a playlist (Phase 02), offline download of a playlist (Phase 04), resume, repeat and reminders (Phase 05), and the real screens (Phase 06).
- Listening to a collection, and turning a collection or bookmarks into a playlist (Phase 03).
- An undo for delete or remove. The store returns the removed item and its place, so a later screen can put it back.

### Tests

- `test/features/quran/quran_playlist_test.dart` covers the model, the store and the developer page's input reader.
- `test/features/quran/quran_playlist_test_screen_test.dart` covers the developer page: create, add, rename, duplicate, restart, the sample playlist, remove and delete.
