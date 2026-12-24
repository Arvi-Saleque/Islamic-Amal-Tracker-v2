# Quran audio playlists

The owner's plan (2026-12-23): as with the audio engine, the core logic comes first and the screens' design last. One phase at a time; Phases 01 to 05 are built so far (Phase 05 without reminders, which come later with the ayah reminder fix).

## Roadmap

| Phase | Work | State |
|---|---|---|
| 01 | Playlist data model and management | Built (`feat/quran-playlist-foundation`, PR #315) |
| 02 | Multi-range audio playback engine | Built (`feat/quran-playlist-playback`, PR #317) |
| 03 | Bookmark and collection integration | Built (`feat/quran-playlist-collection-integration`, PR #318) |
| 04 | Playlist offline download | Built (`feat/quran-playlist-offline-download`, PR #319) |
| 05 | Resume, repeat and reminder | Settings, repeat and resume built (`feat/quran-playlist-listening-settings`, PR #320); reminders later, with the ayah reminder fix (owner's decision) |
| 06 | Production UI/UX design | Being built in stacked PRs: pages (`feat/quran-playlist-ui`), adding from the reader, bookmarks and collections, the players |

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

### Owner's note for Phase 06 (2026-12-23)

The developer page's typed format (`2:255`) is only for testing. The production screens must use the app's usual surah picker with separate ayah fields, as elsewhere in the reader.

### Not built yet (later phases)

- Offline download of a playlist (Phase 04), resume, repeat and reminders (Phase 05), and the real screens (Phase 06).
- Listening to a collection, and turning a collection or bookmarks into a playlist (Phase 03).
- An undo for delete or remove. The store returns the removed item and its place, so a later screen can put it back.

### Tests

- `test/features/quran/quran_playlist_test.dart` covers the model, the store and the developer page's input reader.
- `test/features/quran/quran_playlist_test_screen_test.dart` covers the developer page: create, add, rename, duplicate, restart, the sample playlist, remove and delete.

## Phase 02 spec (owner's prompt, in short)

The full prompt is kept in the project's spec folder (`quran-specs/audio-playlist/phase-02.md`). One press of Play plays every entry in the user's order: whole surahs, single ayahs, ranges (also across surahs), non-contiguous ranges and repeats on purpose; never the ayahs between entries, never deduplicated. Reuse the one controller, just_audio engine and background service; offline first; fallback sources and bismillah rules per entry. A playlist-aware state tracked by occurrence (entry and position, not the Quran reference). Play from the start, an entry or an ayah in an entry; next/previous ayah and entry; seek; pause, resume, stop; stop after the last entry. One session: a playlist replaces a range and the other way round; a fixed copy plays, so edits don't change it; deletion and account change handled; nothing starts at launch. The playlist's own recording, else the usual; never mixed reciters; changing reciter keeps the place. Background, lock screen, interruptions, alarms as before. A failed ayah stops there with retry and skip; skipped is never heard. Low-end phones: no eager preparation of thousands of files, no copied files. Developer page extended. Not in this phase: production UI, bookmark and collection listening, playlist downloads, persistent resume, playlist repeat, reminders, more reciters, statistics.

## What Phase 02 built

**How it plays.** A playlist becomes one plan for the same `QuranAudioController` that plays single ranges, so nothing else in the audio stack changed.

- `planQuranPlaylist` (`domain/quran_playlist_playback.dart`) plans every entry with the usual `planQuranAudio` and joins the clips in order with `QuranAudioPlan.joined`. Each entry keeps the normal bismillah rules for its own start, and the ayahs between entries are never in the plan.
- A joined plan has `range == null` and a `queue` (`QuranAudioQueue`). The queue is a fixed copy of the playlist: its id, name, and for each entry its id, range, first clip, clip count and ayah count.
- A repeated entry gets its own clips, so the controller's `heard` and `skipped` sets (by clip index) track each occurrence apart. The same ayah in two entries is two clips.
- The engine gets one playlist of every clip, as for a long range. just_audio prepares lazily (`setAudioSources` with lazy preparation), so only the next items are opened. Repeats point at the same downloaded or cached file; nothing is copied.

**Controller changes** (`data/quran_audio_player.dart`), kept small:

- `_wrap()` returns null for a playlist, so it always stops after its last entry. The existing range-repeat option does not loop a playlist; playlist repeat is Phase 05. Ayah repeat, pauses, speed and the sleep timer work as for a range.
- `nextEntry()` and `previousEntry()` jump to the first clip of the next or previous entry, and do nothing past either end. Next and previous ayah, seek, pause, retry, skip and stop are the existing methods.

**Starting** (`data/quran_playlist_player.dart`, `quranPlaylistPlayerProvider`):

- `play(playlist, labels, {entryIndex, ayah})` builds the plan in the playlist's own recording when it has one (`quranPlaylistRecording`), else the listener's usual choice. A quality the reciter lacks becomes one it has, and a reciter that no longer exists falls back to the usual one. All entries always use one recording.
- It resolves the plan through `QuranAudioLibrary.resolve` (download > cache > stream > fallback), then calls `controller.start`. This replaces whatever was playing; nothing starts by itself.
- `changeRecording(reciter, quality)` plans the playing copy again and starts at the same entry and ayah (`quranPlaylistSamePlace`). It keeps the position when the clip type matches, keeps what was heard, and keeps the sleep timer.
- `stopIfGone(list)` stops playback when the playing playlist is no longer saved, after a delete or another account signing in. `QuranAudioRecoveryWatcher` listens to the saved playlists only while a playlist plays.

**State.** `quranPlaylistProgress(state)` gives the entry index and id, the ayah in the entry, the occurrence number in the whole playlist, the totals, and heard and skipped occurrences (a skipped one never counts as heard). Status, position, source and errors are the controller's own state.

**Notification and lock screen.** The title is the ayah, as before. The album is "playlist name · অংশ ২/৭ · আয়াত ১/১" (`QuranAudioLabels.playlist`). Media buttons do next and previous ayah, across entries. A playlist session is not saved for resume (Phase 05).

**What other screens do with a playlist.** They ignore it, because `range` is null. The mini player and full player screen show only ranges, and the completion sheet does not open. The error sheet works, with retry and skip. A notification tap opens the developer page while a playlist plays.

**Developer page.**

- ▶ plays the playlist. Tapping an entry plays from it, and a long press asks for an ayah in it.
- A panel shows the status, the surah and ayah, item n/N, the ayah in the item, the overall occurrence, heard and skipped counts, and the source and recording.
- Controls: previous and next item, previous and next ayah, play/pause, stop, a seek bar, retry and skip on an error, and a button that switches reciter at the same place.
- The entry playing is marked in the list.

**Tests.**

- `test/features/quran/quran_playlist_playback_test.dart` (31): the plan (order, gaps, repeats, overlaps, single ayahs, bismillah, first and last ayah, empty, invalid, no source), the recording choice, progress by occurrence, the controller (continuous play, no wrap, start points, entry and ayah navigation, rapid taps, pause, stop, stale events, errors with retry and skip, failure on the last ayah, session replacement, the fixed copy, delete or account change, reciter change, notification words, single range unchanged) and offline resolution.
- `quran_playlist_test_screen_test.dart` adds a playback test of the developer page.

**Not in Phase 02.** Playlist screens in the real player and mini player (Phase 06), bookmark and collection listening (Phase 03), playlist downloads (Phase 04), resume, repeat and reminders (Phase 05).

## Phase 03 spec (owner's prompt, in short)

The full prompt is kept in the project's spec folder (`quran-specs/audio-playlist/phase-03.md`).

- Play a collection directly, with no saved playlist: valid references in the collection's display order, as a passing in-memory copy on the Phase 02 engine. No temporary records, and the collection is never changed. A passing copy must not be stopped by `stopIfGone()`; saved and passing queues are told apart by their source, and a queue still stops when the account changes.
- Bookmarks: play one, a selection in the order chosen (never put in Quran order unless asked), all of them, or start from a chosen one.
- Make a permanent playlist from selected or all bookmarks, or from selected entries or a whole collection. It is separate: later edits to the source never touch it.
- Add to an existing playlist: one ayah, a surah, a range, selected bookmarks, collection entries or a whole collection. Each add is all at once (atomic), order and bounds are kept, repeats on purpose are allowed, and one tap sent twice adds once.
- References only. Never copy notes or personal information, never show a collection's content on the lock screen unnecessarily, keep account-specific storage, and never change or delete bookmarks or collections.
- Validation: empty collection or selection, invalid or deleted items, duplicates, unsupported types, and account changes during an action. Say clearly what was left out, and never play unintended ayahs.
- The developer page is extended. No production UI, downloads, resume, repeat, reminders, reciters or statistics.

### The owner's design decision

Listening from a collection works two ways. "Play directly" is a passing queue built from the collection as it is now. "Make a playlist" is a separate, permanent playlist. A playlist made from a collection stays when the collection is deleted.

The owner's example collection, "আমার প্রিয় আয়াত": 2:255, 13:28, 94:5–6 and 39:53, all played with one tap and no playlist made.

### Owner's note for Phase 04 (2026-12-23)

Offline download must keep one file per ayah on the phone, even when the same ayah is in five playlists. Deleting one playlist must never break another playlist's audio. The existing downloads already store each file once per recording and ayah (`QuranAudioFileKey`), and Phase 02 never copies files, so Phase 04 builds on that.

## What Phase 03 built

### Sources

`domain/quran_playlist_sources.dart`

- `quranPlaylistPick(wanted, inSource, data)` checks the wanted ayahs against the source and the Quran, in the given order. Each one left out comes back with a reason: `invalid` (not an ayah), `missing` (no longer in the source) or `duplicate` (chosen twice in one selection).
- `quranCollectionPick(collection, data, sort, only)` gives a collection's ayahs in the order its page shows them. The page opens newest first, so `QuranSavedSort.newest` is the default; another sort can be passed. With `only`, the selection keeps the page order.
- Collections and bookmarks hold only single ayahs, so each becomes one ayah entry. The usual bismillah rule applies: an entry at ayah 1 of a surah (not 1 or 9) gets it.
- `quranTransientPlaylist(id, pick)` makes a passing, never-saved playlist for playing directly. Its entry ids are fixed by position.

### Passing queues

- `QuranAudioQueue.source` is `playlist`, `collection` or `bookmarks`; `isTransient` is true for the last two.
- `stopIfGone()` ignores passing queues, so they are never stopped for missing from the saved playlists. A saved playlist still stops when it is deleted.
- Any queue stops when the account changes (`stopIfAccountChanged`, `quranAccountKeyProvider` from the auth state). `QuranAudioRecoveryWatcher` watches the account only while a queue plays.
- Edits to the source during playback never change what plays: the plan is a fixed copy.
- On the lock screen a passing queue shows only "কালেকশন" or "বুকমার্ক", never the collection's name, and `queue.name` is empty.

### Saving

`data/quran_playlist_import.dart`, `QuranPlaylistImporter`, `quranPlaylistImporterProvider`.

- `fromCollection(id, {sort, only})` and `fromBookmarks({selected, mushafOrder})` pick the ayahs. Bookmarks keep the order chosen, or, for all, the list's order (newest first). They go into Quran order only with `mushafOrder`.
- `createPlaylist(name, pick)` uses the store's `createPlaylistWith` and `addToPlaylist(id, pick)` uses `addEntries`. Each is one write: all or nothing, with order kept. A playlist that already has those ayahs gets them again (repeats are allowed).
  - One `requestId` per tap: a second submission adds nothing. For a new playlist, the one already made is returned.
  - The account is read before picking and checked again just before writing (`stillSameAccount`). If it changed, nothing is written and the result is `accountChanged`.
- `addSurah`, `addAyah` and `addRange` add the current surah, ayah or range.
- Only references are written: never a bookmark's label, a note or a collection's name. Bookmarks and collections are only read; no playlist action changes or deletes them.

### Playing directly

`playCollection(id, labels, {sort, only, from})` and `playBookmarks(labels, {selected, from})` play a passing copy on the one shared player, through the Phase 02 path. The same reciter rules, offline-first resolution, bismillah, retry, skip and occurrence tracking apply. Each returns the pick, so the caller can say what was left out.

### Errors

New store errors: `emptySelection` and `accountChanged`. An empty collection or selection plays nothing (`QuranPlaylistPlayError.empty`).

### Developer page

The new "কালেকশন ও বুকমার্ক থেকে" page:

- Pick Collection or Bookmarks; pick a collection from a list.
- Tick ayahs; each shows its pick order.
- Play all or the chosen ones, or ▶ on a row to start there.
- Make a new playlist, or add to an existing one.
- A line shows how many ayahs were taken and what was left out and why.
- The playback panel is the same as on a playlist's page.

### Tests

- `test/features/quran/quran_playlist_sources_test.dart` (21):
  - Collections played directly: no save, page order, survives saved-store updates, source edits during play, lock-screen privacy, start point, empty, gone and invalid.
  - Bookmarks: selection order, all, Quran order only on request, one, start point, duplicates, deleted ones, empty selection, references-only.
  - Playlists made from a collection stay separate from it.
  - Bulk adds: order, double-tap guard, repeats on purpose, all-or-nothing.
  - Exact bounds for surah, ayah and range adds.
  - Account change while adding, and while playing; the account key.
  - Offline-first resolution.
- `quran_playlist_test_screen_test.dart` adds a test of the developer page.

### Not in Phase 03

Production screens (Phase 06), playlist downloads (Phase 04), resume, repeat and reminders (Phase 05).

## Phase 04 spec (owner's prompt, in short)

The full prompt is kept in the project's spec folder (`quran-specs/audio-playlist/phase-04.md`).

- Download a whole saved playlist: surahs, ayahs, ranges, cross-surah, overlapping and repeated entries. Use the playlist's recording rules and download the unique files, bismillah files included.
- One stored file per recording edition, reciter, quality and ayah, shared by playlists, repeats, ayah, range, surah and whole-Quran downloads and by requests running at once. Never copy files into playlist folders; keep recordings apart.
- Summary: entries, ayah occurrences, unique files, already downloaded, missing, the size still needed, the real stored size and the extra storage. Estimates are kept apart from real sizes. Offline readiness never counts the temporary cache.
- Operations: download all, download the missing, pause, resume, cancel, retry, check, remove. They run on the existing queue, with no new downloader or service. Cancelling one download never cancels a shared file another one needs.
- States: not downloaded, partial, queued, downloading, paused, offline ready, missing new content, failed.
- Edits after a download: reorder or rename downloads nothing; an added entry needs only its missing files; a removed entry deletes no file; a reciter or quality change recalculates and keeps the old files. A request is a fixed copy.
- Shared ownership and deletion, the most important part:
  - Every deletion path knows the files playlists own, and other playlists, saved ranges and surahs, single downloads, the whole Quran, running downloads and active playback are all protected.
  - Example: A has 30–40 and B has 35–50; removing A removes only 30–34.
  - Deleting a playlist itself deletes no file, and no file is left invisible.
  - Protection works both ways, is account-aware and needs no destructive migration.
  - Owners are checked again right before deleting, the #302 race fixes and try/finally stay, and partial failures are handled.
- Offline playback: download > cache > network. An incomplete playlist stops at the missing occurrence, with retry or skip.
- Low-end phones: no audio read into memory, no full scans on every tick, no new native service.
- The developer page is extended. Not in this phase: production UI, reminders, resume, repeat settings, new reciters, statistics.

### The owner's examples

The owner's example: "ঘুমানোর আগে" (Mulk, Kursi, Ikhlas), "সকালের আমল" (Kursi, Ikhlas, Falaq, Nas) and "মুখস্থ অনুশীলন" (Ikhlas, Falaq, Nas). In one recording, Ikhlas is downloaded once.

The owner's delete rules:

| Action | Result |
|---|---|
| Delete a playlist | The playlist goes; its audio stays |
| Remove a download | Removes only the files nothing else needs |
| Clear cache | Downloads stay |
| Remove an ayah from a playlist | No file is deleted |

### Owner's idea for Phase 05 (2026-12-23, not built)

Each playlist gets its own listening settings, used automatically whenever it plays, with nothing to change each time. Examples:

- "ঘুমানোর আগে": play once, reminder at 10 PM.
- "সকালের আমল": reminder after Fajr.
- "মুখস্থ অনুশীলন": each ayah 5 times, with an equal-length pause.
- "দৈনিক তিলাওয়াত": start where it stopped yesterday.

## What Phase 04 built

### The queue

- `QuranAudioDownloadKind.playlist` is a new kind of job.
- `QuranAudioDownloadManager.addKeys(reciterId, quality, keys, playlistId)` asks for exactly a playlist's unique files. The job keeps its own file list and playlist id, so a restart brings it back as it was.
- It is the same queue: one item per file. A file already on the phone, or already queued by any download, is never fetched again, and a shared item is fetched once for every job that asks for it.
- Cancelling one job drops only the files no other job asks for; finished files stay.
- `itemStates(keys)` tells queued, downloading and failed apart.
- The job list on the downloads page titles these jobs "প্লেলিস্ট" (`quranDlPlaylist`), never the playlist's name.

### Ownership

`data/quran_playlist_downloads.dart`

- `QuranPlaylistDownloadRecord` holds the playlist id, account, reciter, quality, the files it owned when last downloaded, and the time. Records are kept per phone (`quran_audio_playlist_downloads_v1`), like the files.
- A playlist only owns shared files, through these records; files never move.
- `requirements(playlist)` gives the recording and the unique files of the same plan playback uses, so the bismillah rules match.

### Summary and status

`summary(playlist)` checks each needed file once (`hasDownload`: complete, with no `.part` left), reads the size of the ones present, and counts cache-only files apart.

- Status comes from the playlist's own job (paused, failed, downloading, queued).
- With no job, it comes from the files: all present means offline ready, none present means not downloaded.
- With some present and a record in this recording, it is missing new content; with no record, partial.
- The size still needed is an estimate (`quranAudioEstimateBytes`); stored sizes are real.

### Operations

- `download` saves the record (the files owned earlier stay in it) and asks the queue for all the files; the queue fetches only what is missing.
- `pause`, `resume`, `cancel` and `retry` act on the playlist's own job.
- A request is a fixed copy: editing the playlist doesn't change a download under way. The next summary shows what is still missing.

### Owners and deletion

**Owners.**

- `liveRecords()` drops a record of this account whose playlist was deleted. Its files stay and appear in the saved recitations as files with no record, where they can be deleted.
- Records of another account always stay and keep protecting their files. Their playlists can't be read from here.
- `ownedByPlaylists()` is every file in a live record, plus what that playlist needs now in that recording.

**Removing a playlist's download** (`removePlan`, `removeDownload`).

- The playlist's own files are those of its current recording plus those in its records.
- A file stays when a saved range record needs it, another downloaded playlist owns it, an unfinished job of any kind asks for it, or the session playing uses it.
- The playlist's own job is cancelled first. The plan is worked out again right before deleting.
- Deleting runs as `beforeDelete`, then the delete, with `afterDelete` in a finally (the #302 order).
- The records go only when every file did. A failed delete keeps the records and lets the queue go on.

**The other direction.** The saved recitations' delete (Scene 18, `confirmQuranAudioDelete`) adds the files downloaded playlists own to `alsoNeeded`, and works the plan out again right before deleting. With no playlist record on the phone it reads nothing more.

**No other path is affected.** Clearing the cache never touches downloads. Deleting a playlist, removing an entry, reordering and renaming touch no file.

### Offline playback

Playback is unchanged: download > cache > network (Phase 02). A missing file stops at that occurrence with retry and skip.

### Developer page

On a playlist's page, "অফলাইন ডাউনলোড" shows:

- The status and recording.
- Entries, ayahs played and unique files.
- On phone (real size), missing (estimated size) and cache-only counts.
- The job's file progress and any waiting reason.
- Buttons: download the missing files, pause, resume, cancel, retry failed, and check again.
- Remove download, with a confirmation that says how many files go, how many stay because something else needs them, and the room freed.

The panel refreshes when the job's state or count changes, not on every byte.

### Tests

`test/features/quran/quran_playlist_download_test.dart` (24):

- Unique files with repeats and overlaps, and the shared bismillah.
- One fetch across five playlists, and files reused from a normal download.
- Recordings kept apart, and concurrent overlapping requests.
- Cancelling one shared download, pause and resume, failure and retry, and restoring after a restart.
- Edits after a download: added ayahs, reorder, rename and removed entries, duplicates, recording changes.
- Deleting the playlist itself, missing and interrupted files, and cache not counting.
- Removing A of A 30–40 and B 35–50, and protection both ways with saved ranges.
- Running downloads and the session playing, another account, a failed delete, and offline resolution.

### Still to test on a phone

Large downloads over real Wi-Fi and mobile data, a full phone, and killing the app mid-download then reopening it. Also playing a downloaded playlist fully offline with the screen off.

## Phase 05: the owner's words (2026-12-23)

The full text is in the spec folder (`quran-specs/audio-playlist/phase-05.md`). Each playlist has its own listening settings, used by themselves whenever it plays, so nothing has to be changed each time. The owner's examples:

| Playlist | Its settings |
|---|---|
| ঘুমানোর আগে | Played once; a reminder at 10 PM |
| সকালের আমল | A reminder after Fajr |
| মুখস্থ অনুশীলন | Each ayah 5 times, with a pause as long as the ayah |
| দৈনিক তিলাওয়াত | Starts where it stopped yesterday |

## What Phase 05 built

### The settings

`QuranPlaylistListening`, in `domain/quran_playlist.dart`, is kept on the playlist as `listening`. A playlist without it plays as before: the player's options, once, from the start.

| Setting | Choices | Stored as |
|---|---|---|
| Each ayah | 1, 2, 3, 5, 10 times, or until Next | `ap` |
| Pause after an ayah | none, 2, 3, 5, 10 seconds, or as long as the ayah | `g` |
| Whole playlist | 1, 2, 3, 5, 10 times, or without end | `pp` |
| Speed | the player's speed, or 0.75–1.5x | `sp` (left out for the player's) |
| Start | from the start, or where it stopped | `st` |

- It is stored in the playlist's JSON under `listen`, in the same synced setting, so it is per account. A value that isn't offered is refused (`invalidSettings`), and broken saved settings read as none.
- The format stays `v: 1` because the field is optional. A build older than this one drops it if it rewrites the playlists, which is acceptable before release.
- Rename, add, reorder and the recording change keep it, and a copy gets it too. `setListening(id, null)` removes it.

### Playing with them

- `planQuranPlaylist` puts the settings on the queue (`QuranAudioQueue.options`, `ownSpeed`). A collection or bookmarks played directly never get any.
- The controller uses them by itself when the playlist starts. The listener's own options are kept aside and given back when anything else starts, or when the player is stopped.
  - With no speed of its own, the playlist keeps the listener's speed.
  - A change made while the playlist plays is for that session only.
- "Whole playlist" repeats the playlist, as range repeats do for a range. The sleep timer's "end of range" stops at the end of a pass.
- A playlist without settings still stops after its last entry, whatever the range-repeat option says (the Phase 02 rule).
- Another reciter (`changeRecording`) keeps the settings, the pass and the session's options.

### Where it stopped

`data/quran_playlist_resume.dart`

- `QuranPlaylistResumeSaver` saves where a saved playlist stands while it plays: on each ayah or status change and every 5 seconds, the way the last range is saved.
  - It saves the entry by id and place, the ayah or bismillah, the second, the recording, and whether it was played to its end.
  - A collection or bookmarks played directly are never saved.
- `QuranPlaylistResumeStore` keeps one place per playlist and account, the newest 50, on this phone only (`quran_audio_playlist_resume_v1`).
- With "where it stopped", Play starts at the saved place:
  - At the same second when the recording is the same; at the start of that ayah in another recording.
  - From the start once it was played to its end.
  - When entries were added or moved, the same entry is found by its id. When that entry was removed, what now stands in its place plays.
  - Another account's place is never used.
- Playing from a chosen entry or ayah always wins. With "from the start", the saved place is ignored.

### Reminders: not built

The owner's examples include a 10 PM reminder and one after Fajr. The owner said on 2026-12-22 that the Quran ayah reminder must work exactly like the app's other reminder module, with the same screens, and that it isn't to be fixed until they say.

That module (`features/reminders`) keeps its reminders in the database, tied to tracker items, and already does fixed times and times after a prayer. Making playlist reminders work the same way means a new kind of reminder there, which touches the alarm data. Building a separate scheduler, as the ayah reminder has, would repeat the problem the owner raised. So reminders wait on the owner's decision, together with the ayah reminder fix.

**The owner's decision (2026-12-23): "পরে একসাথে".** Playlist reminders are built later, together with the ayah reminder fix, so both work like the app's other reminder module (the same screens, fixed times and times after a prayer). Nothing is built for them now.

### Developer page

On a playlist's page:

- A line shows its settings (or "নিজের সেটিং নেই").
- "শোনার সেটিং" opens a dialog with the five settings, Save, and "সেটিং মুছুন".
- A line shows where it stopped last time, with a refresh.
- ▶ starts as the settings say. Tapping an entry still starts there.
- The player panel adds the ayah repeat count, the playlist pass, the pause and the speed, and "নিজের সেটিং" when the playlist's settings are in use.

### Tests

`test/features/quran/quran_playlist_listening_test.dart` (17) covers:

- Settings saved and read, bad values dropped, the store keeping, copying and removing them, and the plan carrying them (not for a collection).
- Ayah repeats with pauses, whole-playlist repeats with and without ayah repeats, and no repeat without settings.
- The listener's options coming back, its own speed, stop, two playlists in a row, and another reciter.
- Where it stopped: the same second, from the start after the end, "from the start" and a chosen entry, edited playlists, another recording, per account and playlist, collections never saved, and the store's limit and serial saves.

`quran_playlist_test_screen_test.dart` adds a test of the settings dialog.

### Still to test on a phone

- "মুখস্থ অনুশীলন" with each ayah 5 times and a pause as long as the ayah, with the screen off.
- A whole playlist repeated, then a range played afterwards with your own options.
- Stopping in the middle, closing the app, and opening and playing the playlist the next day from the same place.

## Phase 06: the owner's words (2026-12-23)

There was no screen spec for this phase. The main chat asked: "তুমি কি এবারও স্ক্রিনগুলো দেবে, নাকি অ্যাপের বর্তমান ডিজাইন মিলিয়ে আমরা নিজেরাই বানিয়ে PR দেব?" The owner answered: "নিজেরাই বানাও".

Their rules from earlier phases still hold:

- The production screens use the app's surah picker with separate ayah boxes, never a typed "2:255".
- Premium UI/UX is the top priority.
- The screens follow the app's themes, with no colours of their own.
- The developer page stays behind `QURAN_DEV_TOOLS`.

Playlist reminders are not part of Phase 06. The owner decided on 2026-12-23 ("পরে একসাথে") that they come later, together with the ayah reminder fix, so that both work like the app's other reminder module.

## What Phase 06 built

### Part 1: the playlist pages (`feat/quran-playlist-ui`)

**The way in.** "তিলাওয়াত শুনুন" now has a "আমার প্লেলিস্ট" row, above "ডাউনলোড করা".

**"আমার প্লেলিস্ট"** (`quran_playlists_screen.dart`) follows the collections page:

- A header with the number of playlists, and a "নতুন প্লেলিস্ট" pill button.
- One card per playlist. Each card shows:
  - its tile and name
  - "৫টি অংশ · ৪৮ আয়াত · প্রায় ১২ মিনিট" (minutes as the listen page counts them, by words)
  - its own settings as small chips
  - a round ▶ that plays it (⏸ while it plays, and the card says "এখন বাজছে")
  - ⋯ with rename, make a copy and delete
- Delete asks first. It says that downloads, bookmarks and collections stay, and it can be undone (`restorePlaylist`).
- The empty state says what a playlist is for and offers "নতুন প্লেলিস্ট".

**A playlist's page** (`quran_playlist_screen.dart`):

- The top card shows:
  - the tile, name and counts
  - "এখন বাজছে · item · ayah" with a progress bar while it plays
  - the "শোনার সেটিং" row (chips, or "প্লেয়ারের সেটিংয়ে, একবার, শুরু থেকে বাজবে")
  - one big button: "প্লেলিস্ট শুনুন", "অংশ ৩ থেকে চালিয়ে যান" (with "where it stopped" and a saved place), or pause and resume while it plays
- "অফলাইনে শোনা" (`QuranPlaylistOfflineCard`) shows:
  - the status in words and a progress bar
  - the space it takes on the phone
  - download with the estimated size, pause, resume, retry and cancel
  - remove, with a confirmation that says how many files go, the room freed, and how many stay because something else uses them
- It refreshes on the download's state and file count, never on every byte.
- "অংশগুলো" lists the items in order:
  - star badge, surah, and what of it ("সম্পূর্ণ সূরা · ৩০ আয়াত", "আয়াত ২৫৫", "আয়াত ২৮৫–২৮৬ · ২ আয়াত")
  - the item playing is marked
  - tap to listen from it, and drag the handle to reorder
  - ⋯ has listen from here, change (single-surah items) and remove, which can be undone (`restoreEntry`, the same entry back in its place)
- "অংশ যোগ করুন" opens the entry sheet. An empty playlist says what to add.

**The entry sheet** (`QuranPlaylistEntrySheet`):

- The app's surah list, then "সম্পূর্ণ সূরা" or "নির্দিষ্ট আয়াত" with "শুরু আয়াত" and "শেষ আয়াত" boxes (Bangla or English digits). These are the same fields as the listen page, now shared in `widgets/quran_listen_fields.dart`.
- One ayah is saved as an ayah, more as a range.
- Wrong numbers are explained under the boxes, and Add stays off until they're right.

**The settings sheet** (`QuranPlaylistSettingsSheet`):

- The playlist's own reciter and quality, chosen from the usual reciter sheet without changing the listener's usual choice (`remember: false`), or "সাধারণ কারি ব্যবহার করুন".
- Chips for each ayah, the pause, the whole playlist, the speed and where it starts.
- "সেটিং সংরক্ষণ করুন", and "প্লেয়ারের সেটিং ব্যবহার করুন" to remove them.

**Words** are in the ARB files (`quranPlaylist…`), in Bangla and English, with the existing repeat, pause and download words reused. Colours come only from the theme (`QuranLook`). Buttons that wait show a spinner and turn off while working.

**Tests.** `test/features/quran/quran_playlist_ui_test.dart` (5):

- Make, fill (surah picker, separate ayah boxes, a refused reversed pair) and list.
- Settings saved and shown, then removed.
- Play from the card and from an item, the item playing marked, remove with undo, and reorder.
- Rename, copy, and delete with undo.
- The dark theme.

### Part 2: adding from where the ayahs are (`feat/quran-playlist-ui-add`)

**"প্লেলিস্টে যোগ করুন"** (`widgets/quran_add_to_playlist_sheet.dart`) says what is being added, then offers "নতুন প্লেলিস্ট" (named in the sheet) or any saved playlist.

- Everything goes in at once, at the end, in its order. It uses the store's `addEntries` / `createPlaylistWith`, so one tap sent twice adds once, and nothing is written if the account changes meanwhile.
- A snack bar says where it went, with "খুলুন" to open that playlist.
- Only references are saved: never a bookmark's label, a note or a collection's name.

**Where it is:**

- **The ayah menu:** "প্লেলিস্টে যোগ করুন", under "এখান থেকে শুনুন" (that ayah).
- **The reader's ⋯:** "এই সূরা প্লেলিস্টে যোগ করুন" (the surah on screen, as a whole-surah item), or "এই আয়াতগুলো প্লেলিস্টে যোগ করুন" when a range is open (one item).
- **Saved ayah cards** on the bookmarks page and in a collection: "প্লেলিস্টে যোগ".
- **A collection's page and the bookmarks list:** "সব শুনুন" and "প্লেলিস্টে যোগ" side by side.
  - "সব শুনুন" plays them directly in the order shown, as a passing copy that is never saved (Phase 03). It says how many were left out.
  - "প্লেলিস্টে যোগ" adds them all in that order.
  - The bookmarks list uses what it shows, its sort and search included.

**A fix on the way:** a collection's "আয়াত যোগ করুন" and sort row overflowed on narrow phones once the sort showed. Both now shorten instead.

**Tests.** `test/features/quran/quran_playlist_add_test.dart` (3): adding to a playlist (order, then open it), a new playlist from the sheet, and a collection listened to directly and added whole (the collection unchanged).

### Part 3: the players (`feat/quran-playlist-ui-player`)

- `quranAudioActive` now counts a playlist (or a collection or bookmarks
  played in order) as well as a single range, so the mini player and the
  full player show it.
- Mini player: the title stays "surah · ayah"; the second line is
  "playlist name · অংশ n/N" in place of the reciter. A collection shows
  "একটি কালেকশন", bookmarks "বুকমার্ক" (a collection's own name is never
  shown, as on the lock screen).
- Full player (`widgets/quran_playlist_player_parts.dart`):
  - heading: the playlist's name, with the surah playing under it;
  - "‹ আগের অংশ · অংশ n/N · পরের অংশ ›" under the controls
    (`controller.previousEntry/nextEntry`);
  - the ayah-list button opens the items sheet (`audio-items-list`,
    `audio-item-<i>`): the item playing is marked, a tap plays from that
    item;
  - reciter: the reciter sheet with `remember: false`, then
    `QuranPlaylistPlayer.changeRecording` (same item and ayah); the usual
    choice stays as it is;
  - download: a saved playlist opens its own page (shared files, one
    offline card); a collection or bookmarks have no download button.
- A notification tap now opens the full player for a playlist too (the
  developer page is only reached from its own menu behind
  `QURAN_DEV_TOOLS`).
- The completion page stays for a single range only (a playlist has its
  own end).
- Tests: `test/features/quran/quran_playlist_player_ui_test.dart`.

### Fix after phone test 1 (2026-12-24): "যেখানে থেমেছিল" after a cold start

- Phone: paused a playlist set to start where it stopped, closed it, came
  back later: no "অংশ N থেকে চালিয়ে যান", and it played from the start.
- Cause: the last place is kept per account. For a few seconds after the
  app starts, the account is not known yet (still signing in), so the
  page looked for a place under "no account", found none, and never
  looked again. A playlist started in those seconds also searched and
  saved under "no account".
- Fix: while the account is unknown, the playlist's own newest place is
  used (a playlist's id is its own); the page reads the place again once
  signed in; a play started then saves under the account as soon as it is
  known. A paused player's second is no longer overwritten when it is
  stopped. The player's log now says which place a playlist started from.
- Settings changed while a playlist plays apply from its next play (owner:
  fine as it is).
- Tests: `test/features/quran/quran_playlist_resume_ui_test.dart`.

### Always where it stopped (owner, 2026-12-24)

Owner's words (Banglish, as written): "kintu start hobe start theke naki
zekhane theme chilo etar ki dorkar ase? shunte shunte thamay dile or kete
dile jau koruk oita sesh kora uchit na normally?" Then, to the proposal
below: "হ্যাঁ, এভাবে করো".

- The "শুরু হবে" setting (from the start / where it stopped) is gone. A
  saved playlist always goes on where it stopped on this phone, with or
  without its own settings.
- When it was stopped part way, the page shows "অংশ N থেকে চালিয়ে যান"
  and a small "শুরু থেকে শুনুন" under it (`playlist-play-start`,
  `QuranPlaylistPlayer.play(fromStart: true)`).
- Played to its end (or never played): the next play starts from the
  first item.
- Tapping an item still plays from that item.
- Stored data: `QuranPlaylistListening.start` stays in the model and in
  saved settings so older data reads (a missing or unknown value reads as
  well); nothing uses it any more.
- Tests: `quran_playlist_listening_test.dart`,
  `quran_playlist_resume_ui_test.dart`.
