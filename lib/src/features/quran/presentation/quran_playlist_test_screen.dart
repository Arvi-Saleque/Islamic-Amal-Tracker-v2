import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../data/quran_audio_player.dart';
import '../data/quran_audio_prefs.dart';
import '../data/quran_audio_service.dart';
import '../data/quran_audio_downloads.dart';
import '../data/quran_playlist_downloads.dart';
import '../data/quran_playlist_import.dart';
import '../data/quran_playlist_player.dart';
import '../data/quran_playlist_store.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../data/quran_playlist_resume.dart';
import '../domain/quran_audio.dart';
import '../domain/quran_audio_playback.dart';
import '../domain/quran_collections.dart';
import '../domain/quran_models.dart';
import '../domain/quran_playlist.dart';
import '../domain/quran_playlist_sources.dart';
import 'quran_audio_player_screen.dart';
import 'quran_audio_ui_common.dart';
import 'quran_l10n.dart';
import 'widgets/quran_surah_picker.dart';

/// Temporary developer page for audio playlists, Phase 01
/// (docs/notes/quran-playlist.md): try every management action and check
/// that playlists survive a restart. No real design and no playback yet;
/// its words stay here, in both languages, until the production screens.
///
/// Shown only in debug and profile builds, or in a release build made
/// with `--dart-define=QURAN_DEV_TOOLS=true`. A normal release build
/// never shows it.
const quranPlaylistDevToolsFlag = bool.fromEnvironment('QURAN_DEV_TOOLS');

bool get quranPlaylistTestVisible => !kReleaseMode || quranPlaylistDevToolsFlag;

Future<void> openQuranPlaylistTest(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => const QuranPlaylistTestScreen()),
    );

/// Reads "67" (a surah), "2:255" (an ayah), "2:285-286" (a range in one
/// surah) or "2:285-3:5" (a range over surahs); Bangla digits too. Null
/// when it is none of these. Whether it is inside the Quran is checked by
/// the store.
@visibleForTesting
QuranPlaylistTarget? quranPlaylistParseTarget(String text) {
  const bn = '০১২৩৪৫৬৭৮৯';
  var t = text.trim();
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(bn[i], '$i');
  }
  t = t.replaceAll(RegExp(r'\s'), '').replaceAll(RegExp('[–—]'), '-');
  final surah = RegExp(r'^(\d{1,3})$').firstMatch(t);
  if (surah != null) return QuranPlaylistTarget.surah(int.parse(surah[1]!));
  final ayah = RegExp(r'^(\d{1,3}):(\d{1,3})$').firstMatch(t);
  if (ayah != null) {
    return QuranPlaylistTarget.ayah(
      QuranRef(int.parse(ayah[1]!), int.parse(ayah[2]!)),
    );
  }
  final range = RegExp(
    r'^(\d{1,3}):(\d{1,3})-(?:(\d{1,3}):)?(\d{1,3})$',
  ).firstMatch(t);
  if (range != null) {
    final s1 = int.parse(range[1]!);
    return QuranPlaylistTarget.range(
      QuranRange(
        QuranRef(s1, int.parse(range[2]!)),
        QuranRef(
          range[3] == null ? s1 : int.parse(range[3]!),
          int.parse(range[4]!),
        ),
      ),
    );
  }
  return null;
}

/// The words for each refusal.
String _errorText(BuildContext context, Object error) {
  final bn = context.isBangla;
  if (error is! QuranPlaylistException) return '$error';
  return switch (error.error) {
    QuranPlaylistError.emptyName => bn ? 'নাম খালি' : 'Name is empty',
    QuranPlaylistError.nameTaken =>
      bn ? 'এই নামে প্লেলিস্ট আছে' : 'A playlist has this name',
    QuranPlaylistError.notFound => bn ? 'পাওয়া যায়নি' : 'Not found',
    QuranPlaylistError.invalidReference =>
      bn ? 'আয়াত বা রেঞ্জ ঠিক নেই' : 'Not a valid ayah or range',
    QuranPlaylistError.invalidPosition =>
      bn ? 'জায়গাটা ঠিক নেই' : 'Not a valid position',
    QuranPlaylistError.unknownAudio =>
      bn ? 'এই কারি বা মান নেই' : 'Unknown reciter or quality',
    QuranPlaylistError.emptySelection =>
      bn ? 'যোগ করার মতো কিছু বাছাই হয়নি' : 'Nothing chosen to add',
    QuranPlaylistError.accountChanged =>
      bn
          ? 'অ্যাকাউন্ট বদলেছে, কিছু সংরক্ষণ হয়নি'
          : 'Account changed; nothing saved',
    QuranPlaylistError.invalidSettings =>
      bn ? 'এই সেটিং দেওয়া যায় না' : 'Not a valid setting',
    QuranPlaylistError.newerData =>
      bn
          ? 'নতুন ভার্সনের অ্যাপে সংরক্ষিত, এখানে বদলানো যাবে না'
          : 'Saved by a newer app version; read only here',
  };
}

class QuranPlaylistTestScreen extends ConsumerStatefulWidget {
  const QuranPlaylistTestScreen({super.key});

  /// How many copies are open (a notification tap opens one only when
  /// none is).
  static int openCount = 0;

  @override
  ConsumerState<QuranPlaylistTestScreen> createState() =>
      _QuranPlaylistTestScreenState();
}

class _QuranPlaylistTestScreenState
    extends ConsumerState<QuranPlaylistTestScreen> {
  @override
  void initState() {
    super.initState();
    QuranPlaylistTestScreen.openCount++;
  }

  @override
  void dispose() {
    QuranPlaylistTestScreen.openCount--;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _PlaylistTestHome(ref: ref);
}

class _PlaylistTestHome extends StatelessWidget {
  const _PlaylistTestHome({required this.ref});

  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bn = context.isBangla;
    final playlists = ref.watch(quranPlaylistsProvider);
    final data = ref.watch(quranDataProvider).value;
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.headerBackground,
        foregroundColor: tokens.textPrimary,
        title: Text(bn ? 'প্লেলিস্ট (ডেভ পরীক্ষা)' : 'Playlists (dev test)'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('playlist-new'),
        backgroundColor: tokens.primaryAccent,
        foregroundColor: tokens.textInverse,
        onPressed: () => _create(context, ref),
        icon: const Icon(Icons.add),
        label: Text(bn ? 'নতুন প্লেলিস্ট' : 'New playlist'),
      ),
      body: playlists.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            96,
          ),
          children: [
            Text(
              bn
                  ? 'অ্যাপ বন্ধ করে আবার খুললেও প্লেলিস্ট থাকা উচিত। প্লেলিস্ট খুলে ▶ চাপলে সব অংশ ক্রমমতো বাজবে।'
                  : 'Playlists should stay after a restart. Open one and press ▶ to hear every item in order.',
              style: TextStyle(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              key: const Key('playlist-sample'),
              onPressed: () => _sample(context, ref),
              child: Text(
                bn ? 'নমুনা: ঘুমানোর আগে' : 'Sample: before sleeping',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              key: const Key('playlist-sources'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const _SourcesTestPage(),
                ),
              ),
              icon: const Icon(Icons.collections_bookmark_outlined),
              label: Text(
                bn
                    ? 'কালেকশন ও বুকমার্ক থেকে'
                    : 'From collections and bookmarks',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (list.isEmpty)
              Text(
                bn ? 'কোনো প্লেলিস্ট নেই' : 'No playlists',
                style: TextStyle(color: tokens.textMuted),
              ),
            for (final p in list)
              Card(
                color: tokens.cardBackground,
                child: ListTile(
                  key: Key('playlist-${p.id}'),
                  title: Text(
                    p.name,
                    style: TextStyle(color: tokens.textPrimary),
                  ),
                  subtitle: Text(
                    _counts(context, p, data),
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                  trailing: Icon(Icons.chevron_right, color: tokens.textMuted),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _PlaylistTestDetail(id: p.id),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final name = await _askText(
      context,
      title: context.isBangla ? 'প্লেলিস্টের নাম' : 'Playlist name',
    );
    if (name == null || !context.mounted) return;
    await _run(
      context,
      () => ref.read(quranPlaylistStoreProvider).createPlaylist(name),
    );
  }

  /// The user's example: Mulk, Baqarah 255, 285–286, Ikhlas, Falaq, Nas.
  Future<void> _sample(BuildContext context, WidgetRef ref) =>
      _run(context, () async {
        final store = ref.read(quranPlaylistStoreProvider);
        final list = await store.getPlaylists();
        final p = await store.createPlaylist(
          quranPlaylistCopyNameOrSelf(list, 'ঘুমানোর আগে'),
        );
        await store.addSurah(p.id, 67);
        await store.addAyah(p.id, const QuranRef(2, 255));
        await store.addRange(
          p.id,
          const QuranRange(QuranRef(2, 285), QuranRef(2, 286)),
        );
        for (final s in [112, 113, 114]) {
          await store.addSurah(p.id, s);
        }
      });
}

/// [name] itself when free, else a free numbered copy of it.
String quranPlaylistCopyNameOrSelf(List<QuranPlaylist> list, String name) =>
    quranPlaylistNameTaken(list, name)
    ? quranPlaylistCopyName(list, name)
    : name;

String _counts(BuildContext context, QuranPlaylist p, QuranData? data) {
  final bn = context.isBangla;
  final entries = context.qn(p.entryCount);
  final ayahs = data == null ? '…' : context.qn(p.ayahCountIn(data));
  return bn
      ? '$entries টি অংশ · $ayahs আয়াত'
      : '$entries items · $ayahs ayahs';
}

String _entryLabel(BuildContext context, QuranPlaylistEntry e) {
  final bn = context.isBangla;
  return switch (e.kind) {
    QuranPlaylistEntryKind.surah =>
      '${context.surahName(e.surah)} (${bn ? 'সম্পূর্ণ' : 'whole'})',
    QuranPlaylistEntryKind.ayah =>
      '${context.surahName(e.surah)} ${context.refLabel(e.start)}',
    QuranPlaylistEntryKind.range =>
      e.start.surah == e.end.surah
          ? '${context.surahName(e.surah)} ${context.qn('${e.start.surah}:${e.start.ayah}–${e.end.ayah}')}'
          : context.qn(
              '${e.start.surah}:${e.start.ayah} – ${e.end.surah}:${e.end.ayah}',
            ),
  };
}

Future<void> _run(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_errorText(context, e))));
  }
}

Future<String?> _askText(
  BuildContext context, {
  required String title,
  String initial = '',
  String? hint,
}) => showDialog<String>(
  context: context,
  builder: (_) => _TextDialog(title: title, initial: initial, hint: hint),
);

/// Owns its text field's controller, so it is disposed only once the
/// dialog has really gone (not while it still animates out).
class _TextDialog extends StatefulWidget {
  const _TextDialog({required this.title, required this.initial, this.hint});

  final String title;
  final String initial;
  final String? hint;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bn = context.isBangla;
    return AlertDialog(
      backgroundColor: context.tokens.bottomSheetBackground,
      title: Text(widget.title),
      content: TextField(
        key: const Key('playlist-text'),
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(bn ? 'বাতিল' : 'Cancel'),
        ),
        TextButton(
          key: const Key('playlist-text-ok'),
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(bn ? 'ঠিক আছে' : 'OK'),
        ),
      ],
    );
  }
}

class _PlaylistTestDetail extends ConsumerWidget {
  const _PlaylistTestDetail({required this.id});

  final String id;

  static const _uuid = Uuid();
  static const _refHint = '67 · 2:255 · 2:285-286 · 2:285-3:5';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final bn = context.isBangla;
    final data = ref.watch(quranDataProvider).value;
    final p = ref
        .watch(quranPlaylistsProvider)
        .value
        ?.where((x) => x.id == id)
        .firstOrNull;
    final store = ref.read(quranPlaylistStoreProvider);
    if (p == null) {
      return Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(backgroundColor: tokens.headerBackground),
      );
    }
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.headerBackground,
        foregroundColor: tokens.textPrimary,
        title: Text(p.name),
        actions: [
          PopupMenuButton<String>(
            key: const Key('playlist-menu'),
            onSelected: (v) => _menu(context, store, p, v),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'rename',
                child: Text(bn ? 'নাম বদলান' : 'Rename'),
              ),
              PopupMenuItem(
                value: 'duplicate',
                child: Text(bn ? 'কপি করুন' : 'Duplicate'),
              ),
              PopupMenuItem(
                value: 'clear',
                child: Text(bn ? 'সব অংশ মুছুন' : 'Clear'),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(bn ? 'প্লেলিস্ট মুছুন' : 'Delete playlist'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _counts(context, p, data),
                  style: TextStyle(color: tokens.textSecondary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    OutlinedButton(
                      key: const Key('playlist-add-surah'),
                      onPressed: () async {
                        final s = await showQuranSurahPicker(context);
                        if (s == null || !context.mounted) return;
                        await _run(context, () => store.addSurah(p.id, s));
                      },
                      child: Text(bn ? 'সূরা যোগ' : 'Add surah'),
                    ),
                    OutlinedButton(
                      key: const Key('playlist-add-ref'),
                      onPressed: () => _add(context, store, p),
                      child: Text(
                        bn ? 'আয়াত / রেঞ্জ যোগ' : 'Add ayah / range',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _PlaybackPanel(
            queueId: p.id,
            onPlay: p.entries.isEmpty ? null : (ref) => _play(context, ref, p),
          ),
          _ListeningPanel(playlist: p),
          _DownloadPanel(playlist: p),
          Expanded(
            child: _PlayingEntryBuilder(
              playlistId: p.id,
              builder: (playingEntryId) => ReorderableListView.builder(
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: p.entries.length,
                onReorder: (from, to) => _run(
                  context,
                  () => store.moveEntry(p.id, from, to > from ? to - 1 : to),
                ),
                itemBuilder: (_, i) {
                  final e = p.entries[i];
                  final now = playingEntryId == e.id;
                  return ListTile(
                    key: Key('entry-${e.id}'),
                    selected: now,
                    selectedTileColor: tokens.cardBackgroundSoft,
                    onTap: () => _play(context, ref, p, entryIndex: i),
                    onLongPress: () => _playFromAyah(context, ref, p, i, e),
                    leading: now
                        ? Icon(
                            Icons.graphic_eq_rounded,
                            color: tokens.primaryAccent,
                          )
                        : Text(
                            context.qn(i + 1),
                            style: TextStyle(color: tokens.textMuted),
                          ),
                    title: Text(
                      _entryLabel(context, e),
                      style: TextStyle(color: tokens.textPrimary),
                    ),
                    subtitle: data == null
                        ? null
                        : Text(
                            bn
                                ? '${context.qn(e.ayahCountIn(data))} আয়াত'
                                : '${e.ayahCountIn(data)} ayahs',
                            style: TextStyle(color: tokens.textSecondary),
                          ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          key: Key('entry-edit-${e.id}'),
                          icon: Icon(
                            Icons.edit_outlined,
                            color: tokens.textMuted,
                          ),
                          onPressed: () => _edit(context, store, p, e),
                        ),
                        IconButton(
                          key: Key('entry-remove-${e.id}'),
                          icon: Icon(
                            Icons.remove_circle_outline,
                            color: tokens.dangerColor,
                          ),
                          onPressed: () => _run(
                            context,
                            () => store.removeEntry(p.id, e.id),
                          ),
                        ),
                        const SizedBox(width: 32),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _playFromAyah(
    BuildContext context,
    WidgetRef ref,
    QuranPlaylist p,
    int entryIndex,
    QuranPlaylistEntry e,
  ) async {
    final text = await _askText(
      context,
      title: context.isBangla
          ? 'এই অংশের কোন আয়াত থেকে?'
          : 'From which ayah of this item?',
      initial: '${e.start.surah}:${e.start.ayah}',
      hint: '2:285',
    );
    if (text == null || !context.mounted) return;
    final target = quranPlaylistParseTarget(text);
    if (target == null || target.kind != QuranPlaylistEntryKind.ayah) {
      await _run(
        context,
        () => throw const QuranPlaylistException(
          QuranPlaylistError.invalidReference,
        ),
      );
      return;
    }
    await _play(context, ref, p, entryIndex: entryIndex, ayah: target.start);
  }

  Future<void> _add(
    BuildContext context,
    QuranPlaylistStore store,
    QuranPlaylist p,
  ) async {
    // One id per dialog: if the same submission arrives twice, the store
    // adds it once.
    final requestId = _uuid.v4();
    final text = await _askText(
      context,
      title: context.isBangla ? 'আয়াত বা রেঞ্জ' : 'Ayah or range',
      hint: _refHint,
    );
    if (text == null || !context.mounted) return;
    final target = quranPlaylistParseTarget(text);
    await _run(context, () async {
      if (target == null) {
        throw const QuranPlaylistException(QuranPlaylistError.invalidReference);
      }
      await store.addEntry(p.id, target, requestId: requestId);
    });
  }

  Future<void> _edit(
    BuildContext context,
    QuranPlaylistStore store,
    QuranPlaylist p,
    QuranPlaylistEntry e,
  ) async {
    final initial = switch (e.kind) {
      QuranPlaylistEntryKind.surah => '${e.surah}',
      QuranPlaylistEntryKind.ayah => '${e.start.surah}:${e.start.ayah}',
      QuranPlaylistEntryKind.range =>
        '${e.start.surah}:${e.start.ayah}-${e.end.surah}:${e.end.ayah}',
    };
    final text = await _askText(
      context,
      title: context.isBangla ? 'অংশ বদলান' : 'Edit item',
      initial: initial,
      hint: _refHint,
    );
    if (text == null || !context.mounted) return;
    final target = quranPlaylistParseTarget(text);
    await _run(context, () async {
      if (target == null) {
        throw const QuranPlaylistException(QuranPlaylistError.invalidReference);
      }
      await store.editEntry(p.id, e.id, target);
    });
  }

  Future<void> _menu(
    BuildContext context,
    QuranPlaylistStore store,
    QuranPlaylist p,
    String action,
  ) async {
    switch (action) {
      case 'rename':
        final name = await _askText(
          context,
          title: context.isBangla ? 'নতুন নাম' : 'New name',
          initial: p.name,
        );
        if (name == null || !context.mounted) return;
        await _run(context, () => store.renamePlaylist(p.id, name));
      case 'duplicate':
        await _run(context, () => store.duplicatePlaylist(p.id));
      case 'clear':
        await _run(context, () => store.clearPlaylist(p.id));
      case 'delete':
        await _run(context, () => store.deletePlaylist(p.id));
        if (context.mounted) Navigator.of(context).pop();
    }
  }
}

/// Plays [p] on the shared player (from an entry, or an ayah in it).
Future<void> _play(
  BuildContext context,
  WidgetRef ref,
  QuranPlaylist p, {
  int? entryIndex,
  QuranRef? ayah,
}) async {
  final bn = context.isBangla;
  final messenger = ScaffoldMessenger.of(context);
  final host = ref.read(quranAudioHostProvider);
  quranAudioOpenPlayerOnNotificationTap(
    host,
    Navigator.of(context, rootNavigator: true),
  );
  final error = await ref
      .read(quranPlaylistPlayerProvider)
      .play(
        p,
        QuranAudioLabels(bangla: bn),
        entryIndex: entryIndex,
        ayah: ayah,
      );
  if (error == null) return;
  messenger.showSnackBar(
    SnackBar(
      content: Text(switch (error) {
        QuranPlaylistPlayError.empty =>
          bn ? 'প্লেলিস্টে কোনো অংশ নেই' : 'The playlist is empty',
        QuranPlaylistPlayError.cannotPlan =>
          bn ? 'এই কারির ফাইল পাওয়া যায়নি' : 'No source for this recording',
        QuranPlaylistPlayError.player =>
          bn ? 'প্লেয়ার চালু হয়নি' : 'The player did not start',
      }),
    ),
  );
}

/// Rebuilds [builder] with the shared player and its state.
class _AudioBuilder extends ConsumerWidget {
  const _AudioBuilder({required this.builder});

  final Widget Function(QuranAudioController? c, QuranAudioState? s) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final host = ref.watch(quranAudioHostProvider);
    return ValueListenableBuilder<QuranAudioController?>(
      valueListenable: host.controllerListenable,
      builder: (_, controller, _) {
        final c = controller ?? host.current;
        if (c == null) return builder(null, null);
        return ValueListenableBuilder<QuranAudioState>(
          valueListenable: c,
          builder: (_, s, _) => builder(c, s),
        );
      },
    );
  }
}

/// Rebuilds the entry list only when the entry playing changes (not on
/// every position tick).
class _PlayingEntryBuilder extends ConsumerStatefulWidget {
  const _PlayingEntryBuilder({required this.playlistId, required this.builder});

  final String playlistId;
  final Widget Function(String? playingEntryId) builder;

  @override
  ConsumerState<_PlayingEntryBuilder> createState() =>
      _PlayingEntryBuilderState();
}

class _PlayingEntryBuilderState extends ConsumerState<_PlayingEntryBuilder> {
  late final QuranAudioHost _host = ref.read(quranAudioHostProvider);
  QuranAudioController? _c;
  String? _entry;

  @override
  void initState() {
    super.initState();
    _host.controllerListenable.addListener(_attach);
    _attach();
  }

  @override
  void dispose() {
    _host.controllerListenable.removeListener(_attach);
    _c?.removeListener(_update);
    super.dispose();
  }

  void _attach() {
    final c = _host.controllerListenable.value ?? _host.current;
    if (c == _c) return;
    _c?.removeListener(_update);
    _c = c;
    c?.addListener(_update);
    _update();
  }

  void _update() {
    final s = _c?.value;
    String? entry;
    if (s != null &&
        s.status != QuranAudioStatus.idle &&
        s.plan?.queue?.playlistId == widget.playlistId) {
      entry = quranPlaylistProgress(s)?.entryId;
    }
    if (entry != _entry && mounted) setState(() => _entry = entry);
  }

  @override
  Widget build(BuildContext context) => widget.builder(_entry);
}

/// Play, where it stands and the controls, for the playlist on the page.
class _PlaybackPanel extends ConsumerWidget {
  const _PlaybackPanel({
    required this.queueId,
    required this.onPlay,
    this.playLabel,
    this.hint = true,
  });

  /// The queue this panel controls (a saved playlist's id, or a passing
  /// copy's id).
  final String queueId;
  final Future<void> Function(WidgetRef ref)? onPlay;
  final String? playLabel;
  final bool hint;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _AudioBuilder(
    builder: (c, s) {
      final tokens = context.tokens;
      final bn = context.isBangla;
      String t(String b, String e) => bn ? b : e;
      final ours =
          c != null &&
          s != null &&
          s.status != QuranAudioStatus.idle &&
          s.plan?.queue?.playlistId == queueId;
      final style = TextStyle(color: tokens.textSecondary);
      if (!ours) {
        final other = s != null && s.status != QuranAudioStatus.idle;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                key: const Key('playlist-play'),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.primaryAccent,
                  foregroundColor: tokens.textInverse,
                ),
                onPressed: onPlay == null ? null : () => onPlay!(ref),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(playLabel ?? t('প্লেলিস্ট বাজান', 'Play playlist')),
              ),
              if (other)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    t(
                      'অন্য কিছু বাজছে; ▶ চাপলে সেটা থেমে এটা শুরু হবে।',
                      'Something else is playing; ▶ replaces it.',
                    ),
                    style: style,
                  ),
                ),
              if (hint)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    t(
                      'কোনো অংশে চাপলে সেখান থেকে, চেপে ধরলে নির্দিষ্ট আয়াত থেকে।',
                      'Tap an item to start there; long press for an ayah.',
                    ),
                    style: TextStyle(color: tokens.textMuted),
                  ),
                ),
            ],
          ),
        );
      }
      final plan = s.plan!;
      final progress = quranPlaylistProgress(s)!;
      final clip = plan.clips[s.index];
      final playing =
          s.status == QuranAudioStatus.playing ||
          s.status == QuranAudioStatus.buffering;
      final statusText = switch (s.status) {
        QuranAudioStatus.idle => t('থামানো', 'Stopped'),
        QuranAudioStatus.loading => t('লোড হচ্ছে', 'Loading'),
        QuranAudioStatus.buffering => t('বাফার হচ্ছে', 'Buffering'),
        QuranAudioStatus.playing => t('বাজছে', 'Playing'),
        QuranAudioStatus.paused => t('বিরতি', 'Paused'),
        QuranAudioStatus.ended => t('শেষ', 'Completed'),
        QuranAudioStatus.error => t('ভুল', 'Error'),
      };
      final where = clip.isBismillah
          ? t(
              'বিসমিল্লাহ · ${context.surahName(clip.ref.surah)}',
              'Bismillah · ${context.surahName(clip.ref.surah)}',
            )
          : '${context.surahName(clip.ref.surah)} ${context.refLabel(clip.ref)}';
      final dur = s.duration ?? Duration.zero;
      return Card(
        key: const Key('playlist-panel'),
        color: tokens.cardBackground,
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$statusText · $where',
                key: const Key('playlist-now'),
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                t(
                  'অংশ ${context.qn(progress.entryIndex + 1)}/${context.qn(progress.entryCount)}'
                      '${progress.ayahInEntry == null ? '' : ' · অংশের আয়াত ${context.qn(progress.ayahInEntry!)}/${context.qn(progress.entry.ayahCount)}'}'
                      '${progress.ayahOccurrence == null ? '' : ' · মোট ${context.qn(progress.ayahOccurrence!)}/${context.qn(progress.ayahCount)}'}',
                  'Item ${progress.entryIndex + 1}/${progress.entryCount}'
                      '${progress.ayahInEntry == null ? '' : ' · ayah ${progress.ayahInEntry}/${progress.entry.ayahCount} of item'}'
                      '${progress.ayahOccurrence == null ? '' : ' · ${progress.ayahOccurrence}/${progress.ayahCount} overall'}',
                ),
                key: const Key('playlist-progress'),
                style: style,
              ),
              Text(
                t(
                  'শোনা ${context.qn(progress.heardAyahs)} · বাদ ${context.qn(progress.skippedAyahs)} · '
                      'উৎস ${c.sourceIdOf(s.index) ?? '-'} · ${plan.reciterId} ${context.qn(plan.quality.kbps)}k',
                  'Heard ${progress.heardAyahs} · skipped ${progress.skippedAyahs} · '
                      'source ${c.sourceIdOf(s.index) ?? '-'} · ${plan.reciterId} ${plan.quality.kbps}k',
                ),
                key: const Key('playlist-counts'),
                style: style,
              ),
              Text(
                t(
                  'আয়াত ${context.qn(s.ayahPlay)}/${_times(context, s.options.ayahPlays)} · '
                      'প্লেলিস্ট ${context.qn(s.rangeCycle)}/${_times(context, plan.queue?.options == null ? 1 : s.options.rangePlays)} · '
                      'বিরতি ${_gapText(context, s.options.gap)} · গতি ${context.qn(s.options.speed)}x'
                      '${plan.queue?.options == null ? '' : ' · নিজের সেটিং'}',
                  'Ayah ${s.ayahPlay}/${_times(context, s.options.ayahPlays)} · '
                      'playlist ${s.rangeCycle}/${_times(context, plan.queue?.options == null ? 1 : s.options.rangePlays)} · '
                      'pause ${_gapText(context, s.options.gap)} · speed ${s.options.speed}x'
                      '${plan.queue?.options == null ? '' : ' · own settings'}',
                ),
                key: const Key('playlist-options'),
                style: style,
              ),
              TextButton.icon(
                key: const Key('playlist-reciter'),
                onPressed: () => _nextReciter(context, ref, plan.reciterId),
                icon: Icon(
                  Icons.record_voice_over_outlined,
                  color: tokens.textSecondary,
                ),
                label: Text(
                  t(
                    'অন্য কারিতে শুনুন (একই জায়গা থেকে)',
                    'Switch reciter (same place)',
                  ),
                ),
              ),
              if (dur > Duration.zero)
                Slider(
                  activeColor: tokens.primaryAccent,
                  inactiveColor: tokens.progressTrack,
                  value: s.position.inMilliseconds
                      .clamp(0, dur.inMilliseconds)
                      .toDouble(),
                  max: dur.inMilliseconds.toDouble(),
                  onChanged: (v) => c.seek(Duration(milliseconds: v.round())),
                ),
              if (s.status == QuranAudioStatus.error) ...[
                Text(
                  s.errorMessage ?? '',
                  style: TextStyle(color: tokens.dangerColor),
                ),
                Row(
                  children: [
                    TextButton(
                      key: const Key('playlist-retry'),
                      onPressed: c.retry,
                      child: Text(t('আবার চেষ্টা', 'Retry')),
                    ),
                    TextButton(
                      key: const Key('playlist-skip'),
                      onPressed: c.canSkipFailed ? c.skipFailed : null,
                      child: Text(t('এটা বাদ দিয়ে চলুন', 'Skip this ayah')),
                    ),
                  ],
                ),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    key: const Key('playlist-prev-entry'),
                    tooltip: t('আগের অংশ', 'Previous item'),
                    onPressed: progress.isFirstEntry ? null : c.previousEntry,
                    icon: Icon(
                      Icons.skip_previous_rounded,
                      color: tokens.textPrimary,
                    ),
                  ),
                  IconButton(
                    key: const Key('playlist-prev'),
                    tooltip: t('আগের আয়াত', 'Previous ayah'),
                    onPressed: c.hasPrevious ? c.previous : null,
                    icon: Icon(
                      Icons.fast_rewind_rounded,
                      color: tokens.textPrimary,
                    ),
                  ),
                  IconButton(
                    key: const Key('playlist-playpause'),
                    tooltip: playing ? t('বিরতি', 'Pause') : t('চালান', 'Play'),
                    onPressed: c.playPause,
                    icon: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: tokens.primaryAccent,
                    ),
                  ),
                  IconButton(
                    key: const Key('playlist-next'),
                    tooltip: t('পরের আয়াত', 'Next ayah'),
                    onPressed: c.hasNext ? c.next : null,
                    icon: Icon(
                      Icons.fast_forward_rounded,
                      color: tokens.textPrimary,
                    ),
                  ),
                  IconButton(
                    key: const Key('playlist-next-entry'),
                    tooltip: t('পরের অংশ', 'Next item'),
                    onPressed: progress.isLastEntry ? null : c.nextEntry,
                    icon: Icon(
                      Icons.skip_next_rounded,
                      color: tokens.textPrimary,
                    ),
                  ),
                  IconButton(
                    key: const Key('playlist-stop'),
                    tooltip: t('থামান', 'Stop'),
                    onPressed: c.stop,
                    icon: Icon(Icons.stop_rounded, color: tokens.dangerColor),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// The next reciter in the app's list, in a quality it has, from the same
/// entry and ayah.
Future<void> _nextReciter(
  BuildContext context,
  WidgetRef ref,
  String current,
) async {
  final i = quranAudioReciters.indexWhere((r) => r.id == current);
  final next = quranAudioReciters[(i + 1) % quranAudioReciters.length];
  final qualities = quranAudioQualitiesFor(next.id);
  if (qualities.isEmpty) return;
  await ref
      .read(quranPlaylistPlayerProvider)
      .changeRecording(next.id, qualities.first);
}

/// Playlist Phase 03: a collection or bookmarks played directly, or made
/// into a playlist, or added to one. Only Quran references are taken.
class _SourcesTestPage extends ConsumerStatefulWidget {
  const _SourcesTestPage();

  @override
  ConsumerState<_SourcesTestPage> createState() => _SourcesTestPageState();
}

class _SourcesTestPageState extends ConsumerState<_SourcesTestPage> {
  static const _uuid = Uuid();
  bool _bookmarks = false;
  String? _collectionId;

  /// Chosen ayahs, in the order they were ticked.
  final List<QuranRef> _chosen = [];
  String? _result;
  bool _busy = false;

  String t(String b, String e) => context.isBangla ? b : e;

  String get _queueId =>
      _bookmarks ? 'bookmarks' : 'collection:${_collectionId ?? ''}';

  void _toggle(QuranRef r) => setState(() {
    if (!_chosen.remove(r)) _chosen.add(r);
  });

  Future<QuranPlaylistPick> _pick() {
    final importer = ref.read(quranPlaylistImporterProvider);
    if (_bookmarks) {
      return importer.fromBookmarks(
        selected: _chosen.isEmpty ? null : [..._chosen],
      );
    }
    return importer.fromCollection(
      _collectionId ?? '',
      only: _chosen.isEmpty ? null : _chosen.toSet(),
    );
  }

  String _summary(QuranPlaylistPick pick, int added) {
    final reasons = {
      for (final x in pick.excluded)
        switch (x.reason) {
          QuranPlaylistSkipReason.invalid => t('ভুল আয়াত', 'invalid'),
          QuranPlaylistSkipReason.missing => t('উৎসে আর নেই', 'gone'),
          QuranPlaylistSkipReason.duplicate => t('দুবার বাছাই', 'chosen twice'),
        },
    };
    final out = pick.excluded.isEmpty
        ? ''
        : t(
            ' · বাদ ${context.qn(pick.excluded.length)} (${reasons.join(', ')})',
            ' · left out ${pick.excluded.length} (${reasons.join(', ')})',
          );
    return t('${context.qn(added)}টা আয়াত', '$added ayahs') + out;
  }

  Future<void> _guard(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _result = _errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _play({QuranRef? from}) => _guard(() async {
    final importer = ref.read(quranPlaylistImporterProvider);
    quranAudioOpenPlayerOnNotificationTap(
      ref.read(quranAudioHostProvider),
      Navigator.of(context, rootNavigator: true),
    );
    final labels = QuranAudioLabels(bangla: context.isBangla);
    final (pick, error) = _bookmarks
        ? await importer.playBookmarks(
            labels,
            selected: _chosen.isEmpty ? null : [..._chosen],
            from: from,
          )
        : await importer.playCollection(
            _collectionId ?? '',
            labels,
            only: _chosen.isEmpty ? null : _chosen.toSet(),
            from: from,
          );
    if (!mounted) return;
    setState(
      () => _result = error == null
          ? t('বাজছে: ', 'Playing: ') + _summary(pick, pick.refs.length)
          : t('বাজানো যায়নি: ', 'Could not play: ') + _summary(pick, 0),
    );
  });

  Future<void> _create() async {
    final name = await _askText(
      context,
      title: t('নতুন প্লেলিস্টের নাম', 'New playlist name'),
    );
    if (name == null || !mounted) return;
    final requestId = _uuid.v4();
    await _guard(() async {
      final pick = await _pick();
      final p = await ref
          .read(quranPlaylistImporterProvider)
          .createPlaylist(name, pick, requestId: requestId);
      if (!mounted) return;
      setState(
        () => _result =
            t('"${p.name}" তৈরি: ', '"${p.name}" made: ') +
            _summary(pick, p.entryCount),
      );
    });
  }

  Future<void> _addTo() async {
    final list = ref.read(quranPlaylistsProvider).value ?? const [];
    if (list.isEmpty) {
      setState(() => _result = t('কোনো প্লেলিস্ট নেই', 'No playlists'));
      return;
    }
    final id = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        backgroundColor: dialogContext.tokens.bottomSheetBackground,
        title: Text(t('কোন প্লেলিস্টে?', 'Which playlist?')),
        children: [
          for (final p in list)
            SimpleDialogOption(
              key: Key('pick-playlist-${p.id}'),
              onPressed: () => Navigator.of(dialogContext).pop(p.id),
              child: Text(p.name),
            ),
        ],
      ),
    );
    if (id == null || !mounted) return;
    final requestId = _uuid.v4();
    await _guard(() async {
      final pick = await _pick();
      final added = await ref
          .read(quranPlaylistImporterProvider)
          .addToPlaylist(id, pick, requestId: requestId);
      if (!mounted) return;
      setState(
        () => _result =
            t('যোগ হয়েছে: ', 'Added: ') + _summary(pick, added.length),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final collections = ref.watch(quranCollectionsProvider).value ?? const [];
    final bookmarks = ref.watch(quranBookmarksProvider).value ?? const [];
    final collection = collections
        .where((c) => c.id == _collectionId)
        .firstOrNull;
    final rows = _bookmarks
        ? [for (final b in bookmarks) b.ref]
        : [
            for (final i in sortQuranSaved(
              collection?.items ?? const <QuranCollectionItem>[],
              QuranSavedSort.newest,
              refOf: (i) => i.ref,
              savedAt: (i) => i.addedAt,
            ))
              i.ref,
          ];
    final ready = _bookmarks || collection != null;
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.headerBackground,
        foregroundColor: tokens.textPrimary,
        title: Text(t('কালেকশন ও বুকমার্ক', 'Collections and bookmarks')),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChoiceChip(
                  key: const Key('source-collection'),
                  label: Text(t('কালেকশন', 'Collection')),
                  selected: !_bookmarks,
                  onSelected: (_) => setState(() {
                    _bookmarks = false;
                    _chosen.clear();
                  }),
                ),
                ChoiceChip(
                  key: const Key('source-bookmarks'),
                  label: Text(t('বুকমার্ক', 'Bookmarks')),
                  selected: _bookmarks,
                  onSelected: (_) => setState(() {
                    _bookmarks = true;
                    _chosen.clear();
                  }),
                ),
                if (!_bookmarks)
                  DropdownButton<String>(
                    key: const Key('source-collection-pick'),
                    value: collection?.id,
                    dropdownColor: tokens.bottomSheetBackground,
                    hint: Text(t('কালেকশন বাছুন', 'Pick a collection')),
                    items: [
                      for (final c in collections)
                        DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (id) => setState(() {
                      _collectionId = id;
                      _chosen.clear();
                    }),
                  ),
              ],
            ),
          ),
          if (ready)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  OutlinedButton(
                    key: const Key('source-create'),
                    onPressed: _busy ? null : _create,
                    child: Text(t('নতুন প্লেলিস্ট', 'New playlist')),
                  ),
                  OutlinedButton(
                    key: const Key('source-add'),
                    onPressed: _busy ? null : _addTo,
                    child: Text(t('প্লেলিস্টে যোগ', 'Add to playlist')),
                  ),
                ],
              ),
            ),
          if (_result != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                _result!,
                key: const Key('source-result'),
                style: TextStyle(color: tokens.textSecondary),
              ),
            ),
          if (ready)
            _PlaybackPanel(
              queueId: _queueId,
              onPlay: _busy ? null : (_) => _play(),
              playLabel: _chosen.isEmpty
                  ? t('সব শুনুন', 'Play all')
                  : t(
                      'বাছাই করা ${context.qn(_chosen.length)}টা শুনুন',
                      'Play ${_chosen.length} chosen',
                    ),
              hint: false,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: Text(
              t(
                'টিক দেওয়ার ক্রমেই বাজবে; কিছু না বাছলে সব, দেখানো ক্রমে। ▶ চাপলে সেই আয়াত থেকে।',
                'Ticked ayahs play in the order ticked; none ticked plays all as shown. ▶ starts there.',
              ),
              style: TextStyle(color: tokens.textMuted),
            ),
          ),
          Expanded(
            child: !ready
                ? const SizedBox.shrink()
                : rows.isEmpty
                ? Center(
                    child: Text(
                      t('কিছু নেই', 'Nothing here'),
                      style: TextStyle(color: tokens.textMuted),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: rows.length,
                    itemBuilder: (_, i) {
                      final r = rows[i];
                      final order = _chosen.indexOf(r);
                      return ListTile(
                        key: Key('source-row-${r.surah}-${r.ayah}'),
                        leading: Checkbox(
                          value: order >= 0,
                          activeColor: tokens.primaryAccent,
                          onChanged: (_) => _toggle(r),
                        ),
                        title: Text(
                          '${context.surahName(r.surah)} ${context.refLabel(r)}',
                          style: TextStyle(color: tokens.textPrimary),
                        ),
                        subtitle: order < 0
                            ? null
                            : Text(
                                t(
                                  'ক্রম ${context.qn(order + 1)}',
                                  'Order ${order + 1}',
                                ),
                                style: TextStyle(color: tokens.textSecondary),
                              ),
                        trailing: IconButton(
                          key: Key('source-play-${r.surah}-${r.ayah}'),
                          tooltip: t('এখান থেকে শুনুন', 'Play from here'),
                          icon: Icon(
                            Icons.play_circle_outline,
                            color: tokens.primaryAccent,
                          ),
                          onPressed: _busy ? null : () => _play(from: r),
                        ),
                        onTap: () => _toggle(r),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Playlist Phase 04: the playlist's offline download, in its recording.
class _DownloadPanel extends ConsumerStatefulWidget {
  const _DownloadPanel({required this.playlist});

  final QuranPlaylist playlist;

  @override
  ConsumerState<_DownloadPanel> createState() => _DownloadPanelState();
}

class _DownloadPanelState extends ConsumerState<_DownloadPanel> {
  QuranPlaylistDownloads? _d;
  QuranPlaylistDownloadSummary? _s;
  Object? _error;
  bool _busy = false;
  bool _open = false;

  /// What the summary was made from: refreshed only when this changes
  /// (not on every progress tick).
  String _seen = '';

  String t(String b, String e) => context.isBangla ? b : e;

  @override
  void didUpdateWidget(covariant _DownloadPanel old) {
    super.didUpdateWidget(old);
    if (_open && !identical(old.playlist, widget.playlist)) _refresh();
  }

  @override
  void dispose() {
    _d?.manager.removeListener(_onManager);
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _open = true);
    try {
      final d = await ref.read(quranPlaylistDownloadsProvider.future);
      if (!mounted) return;
      _d = d;
      d.manager.addListener(_onManager);
      await _refresh();
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _onManager() {
    final d = _d;
    if (d == null) return;
    final j = d.manager.jobs
        .where((j) => j.playlistId == widget.playlist.id)
        .lastOrNull;
    final seen =
        '${j?.id}|${j?.status}|${j?.doneFiles}|${j?.failedFiles}|'
        '${d.manager.wait}|${d.manager.activeFiles > 0}';
    if (seen == _seen) return;
    _seen = seen;
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final d = _d;
    if (d == null) return;
    final s = await d.summary(widget.playlist);
    if (mounted) setState(() => _s = s);
  }

  Future<void> _act(Future<void> Function(QuranPlaylistDownloads d) f) async {
    final d = _d;
    if (d == null || _busy) return;
    setState(() => _busy = true);
    try {
      await f(d);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refresh();
    }
  }

  Future<void> _remove() async {
    final d = _d;
    if (d == null) return;
    final plan = await d.removePlan(widget.playlist);
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: c.tokens.bottomSheetBackground,
        title: Text(t('ডাউনলোড মুছবেন?', 'Remove download?')),
        content: Text(
          t(
            'মুছবে ${c.qn(plan.remove.length)}টা ফাইল (${quranAudioSize(c, plan.bytes)} খালি হবে)। '
                'থাকবে ${c.qn(plan.keep.length)}টা, যেগুলো অন্য প্লেলিস্ট বা ডাউনলোডে লাগে। প্লেলিস্টটা থাকবে।',
            'Removes ${plan.remove.length} files (frees ${quranAudioSize(c, plan.bytes)}). '
                'Keeps ${plan.keep.length} another playlist or download needs. The playlist stays.',
          ),
          key: const Key('dl-remove-plan'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(t('বাতিল', 'Cancel')),
          ),
          TextButton(
            key: const Key('dl-remove-ok'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(
              t('মুছুন', 'Remove'),
              style: TextStyle(color: c.tokens.dangerColor),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _act((d) async {
      // Worked out again inside, right before deleting.
      await d.removeDownload(widget.playlist);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final style = TextStyle(color: tokens.textSecondary);
    if (!_open) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: TextButton.icon(
            key: const Key('dl-open'),
            onPressed: _start,
            icon: Icon(Icons.download_outlined, color: tokens.primaryAccent),
            label: Text(t('অফলাইন ডাউনলোড', 'Offline download')),
          ),
        ),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          t('ফোনের স্টোরেজ পড়া যায়নি', 'Phone storage is not available'),
          style: TextStyle(color: tokens.dangerColor),
        ),
      );
    }
    final s = _s;
    if (s == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: LinearProgressIndicator(),
      );
    }
    final statusText = switch (s.status) {
      QuranPlaylistDownloadStatus.notDownloaded => t(
        'ডাউনলোড করা হয়নি',
        'Not downloaded',
      ),
      QuranPlaylistDownloadStatus.partial => t('আংশিক', 'Partly downloaded'),
      QuranPlaylistDownloadStatus.queued => t('অপেক্ষায়', 'Queued'),
      QuranPlaylistDownloadStatus.downloading => t(
        'ডাউনলোড চলছে',
        'Downloading',
      ),
      QuranPlaylistDownloadStatus.paused => t('বিরতিতে', 'Paused'),
      QuranPlaylistDownloadStatus.offlineReady => t(
        'অফলাইনে প্রস্তুত',
        'Offline ready',
      ),
      QuranPlaylistDownloadStatus.missingNew => t(
        'নতুন আয়াত ডাউনলোড বাকি',
        'New ayahs not downloaded',
      ),
      QuranPlaylistDownloadStatus.failed => t('ব্যর্থ', 'Failed'),
    };
    final job = s.job;
    final wait = _d?.manager.wait;
    return Card(
      key: const Key('dl-panel'),
      color: tokens.cardBackground,
      margin: const EdgeInsets.all(AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$statusText · ${s.reciterId} ${context.qn(s.quality.kbps)}k',
              key: const Key('dl-status'),
              style: TextStyle(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              t(
                '${context.qn(s.entries)} অংশ · ${context.qn(s.occurrences)} আয়াত বাজবে · '
                    'আলাদা ফাইল ${context.qn(s.uniqueFiles)}টা',
                '${s.entries} items · ${s.occurrences} ayahs played · '
                    '${s.uniqueFiles} unique files',
              ),
              key: const Key('dl-counts'),
              style: style,
            ),
            Text(
              t(
                'ফোনে আছে ${context.qn(s.presentFiles)} (${quranAudioSize(context, s.storedBytes)}) · '
                    'বাকি ${context.qn(s.missingFiles)} (আনুমানিক ${quranAudioSize(context, s.estimatedMissingBytes)})'
                    '${s.cachedOnly > 0 ? ' · শুধু ক্যাশে ${context.qn(s.cachedOnly)}' : ''}',
                'On phone ${s.presentFiles} (${quranAudioSize(context, s.storedBytes)}) · '
                    'missing ${s.missingFiles} (about ${quranAudioSize(context, s.estimatedMissingBytes)})'
                    '${s.cachedOnly > 0 ? ' · cache only ${s.cachedOnly}' : ''}',
              ),
              key: const Key('dl-files'),
              style: style,
            ),
            if (job != null) ...[
              const SizedBox(height: AppSpacing.xs),
              LinearProgressIndicator(
                value: job.totalFiles == 0
                    ? null
                    : job.doneFiles / job.totalFiles,
                color: tokens.primaryAccent,
                backgroundColor: tokens.progressTrack,
              ),
              Text(
                t(
                  'ফাইল ${context.qn(job.doneFiles)}/${context.qn(job.totalFiles)}'
                      '${job.failedFiles > 0 ? ' · ব্যর্থ ${context.qn(job.failedFiles)}' : ''}'
                      '${wait == null || wait == QuranAudioWait.none ? '' : ' · ${wait.name}'}',
                  'Files ${job.doneFiles}/${job.totalFiles}'
                      '${job.failedFiles > 0 ? ' · failed ${job.failedFiles}' : ''}'
                      '${wait == null || wait == QuranAudioWait.none ? '' : ' · ${wait.name}'}',
                ),
                key: const Key('dl-progress'),
                style: style,
              ),
            ],
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                if (s.missingFiles > 0 && job == null)
                  TextButton(
                    key: const Key('dl-download'),
                    onPressed: _busy
                        ? null
                        : () => _act((d) => d.download(widget.playlist)),
                    child: Text(t('বাকিগুলো ডাউনলোড', 'Download missing')),
                  ),
                if (s.status == QuranPlaylistDownloadStatus.downloading ||
                    s.status == QuranPlaylistDownloadStatus.queued)
                  TextButton(
                    key: const Key('dl-pause'),
                    onPressed: () => _act((d) => d.pause(widget.playlist)),
                    child: Text(t('বিরতি', 'Pause')),
                  ),
                if (s.status == QuranPlaylistDownloadStatus.paused)
                  TextButton(
                    key: const Key('dl-resume'),
                    onPressed: () => _act((d) => d.resume(widget.playlist)),
                    child: Text(t('আবার চালান', 'Resume')),
                  ),
                if (s.status == QuranPlaylistDownloadStatus.failed)
                  TextButton(
                    key: const Key('dl-retry'),
                    onPressed: () => _act((d) => d.retry(widget.playlist)),
                    child: Text(t('ব্যর্থগুলো আবার', 'Retry failed')),
                  ),
                if (job != null)
                  TextButton(
                    key: const Key('dl-cancel'),
                    onPressed: () => _act((d) => d.cancel(widget.playlist)),
                    child: Text(t('বাতিল', 'Cancel')),
                  ),
                if (s.presentFiles > 0)
                  TextButton(
                    key: const Key('dl-remove'),
                    onPressed: _busy ? null : _remove,
                    child: Text(
                      t('ডাউনলোড মুছুন', 'Remove download'),
                      style: TextStyle(color: tokens.dangerColor),
                    ),
                  ),
                TextButton(
                  key: const Key('dl-refresh'),
                  onPressed: _busy ? null : _refresh,
                  child: Text(t('আবার দেখুন', 'Check again')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A play count (0 = without end).
String _times(BuildContext context, int n) => n == 0 ? '∞' : context.qn(n);

String _gapText(BuildContext context, QuranGapMode g) {
  final bn = context.isBangla;
  return switch (g) {
    QuranGapMode.off => bn ? 'নেই' : 'none',
    QuranGapMode.adaptive => bn ? 'আয়াতের সমান' : 'as long as the ayah',
    _ =>
      bn
          ? '${context.qn(g.fixed!.inSeconds)} সেকেন্ড'
          : '${g.fixed!.inSeconds} s',
  };
}

/// A playlist's own listening settings (Phase 05) and where it stopped
/// last time.
class _ListeningPanel extends ConsumerStatefulWidget {
  const _ListeningPanel({required this.playlist});

  final QuranPlaylist playlist;

  @override
  ConsumerState<_ListeningPanel> createState() => _ListeningPanelState();
}

class _ListeningPanelState extends ConsumerState<_ListeningPanel> {
  QuranPlaylistResumePoint? _point;

  String t(String b, String e) => context.isBangla ? b : e;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPoint());
  }

  @override
  void didUpdateWidget(covariant _ListeningPanel old) {
    super.didUpdateWidget(old);
    if (!identical(old.playlist, widget.playlist)) unawaited(_loadPoint());
  }

  Future<void> _loadPoint() async {
    final store = ref.read(quranPlaylistPlayerProvider).resumeStore;
    final point = await store?.pointOf(
      widget.playlist.id,
      ref.read(quranAccountKeyProvider),
    );
    if (mounted) setState(() => _point = point);
  }

  String _summary(QuranPlaylistListening? l) {
    if (l == null) {
      return t(
        'নিজের সেটিং নেই: প্লেয়ারের সেটিংয়ে একবার, শুরু থেকে',
        'No own settings: the player\'s options, once, from the start',
      );
    }
    final speed = l.speed == null
        ? t('প্লেয়ারের গতি', 'player\'s speed')
        : '${context.qn(l.speed!)}x';
    final start = l.start == QuranPlaylistStart.lastPlace
        ? t('যেখানে থেমেছিল', 'where it stopped')
        : t('শুরু থেকে', 'from the start');
    return t(
      'প্রতি আয়াত ${_times(context, l.ayahPlays)} বার · বিরতি ${_gapText(context, l.gap)} · '
          'পুরো প্লেলিস্ট ${_times(context, l.playlistPlays)} বার · $speed · $start',
      'Each ayah ${_times(context, l.ayahPlays)}× · pause ${_gapText(context, l.gap)} · '
          'playlist ${_times(context, l.playlistPlays)}× · $speed · $start',
    );
  }

  String _pointText(QuranPlaylistResumePoint p) {
    if (p.finished) {
      return t(
        'শেষবার পুরোটা শোনা হয়েছে',
        'Last time it was played to the end',
      );
    }
    final where = p.isBismillah
        ? t(
            'বিসমিল্লাহ · ${context.surahName(p.ayah.surah)}',
            'Bismillah · ${context.surahName(p.ayah.surah)}',
          )
        : '${context.surahName(p.ayah.surah)} ${context.refLabel(p.ayah)}';
    return t(
      'শেষবার থেমেছিল: অংশ ${context.qn(p.entryIndex + 1)} · $where',
      'Stopped last time: item ${p.entryIndex + 1} · $where',
    );
  }

  Future<void> _edit() async {
    final store = ref.read(quranPlaylistStoreProvider);
    final result = await showDialog<_ListeningResult>(
      context: context,
      builder: (_) => _ListeningDialog(initial: widget.playlist.listening),
    );
    if (result == null || !mounted) return;
    await _run(
      context,
      () => store.setListening(widget.playlist.id, result.listening),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l = widget.playlist.listening;
    final point = _point;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _summary(l),
                  key: const Key('listen-summary'),
                  style: TextStyle(color: tokens.textSecondary),
                ),
              ),
              TextButton(
                key: const Key('listen-edit'),
                onPressed: _edit,
                child: Text(t('শোনার সেটিং', 'Listening settings')),
              ),
            ],
          ),
          if (point != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _pointText(point),
                    key: const Key('listen-point'),
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                ),
                IconButton(
                  key: const Key('listen-point-refresh'),
                  tooltip: t('আবার দেখুন', 'Check again'),
                  onPressed: _loadPoint,
                  icon: Icon(Icons.refresh, color: tokens.textSecondary),
                ),
              ],
            )
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const Key('listen-point-refresh'),
                onPressed: _loadPoint,
                child: Text(
                  t('কোথায় থেমেছিল দেখুন', 'Check where it stopped'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The dialog's answer: settings, or none (removed).
class _ListeningResult {
  const _ListeningResult(this.listening);

  final QuranPlaylistListening? listening;
}

class _ListeningDialog extends StatefulWidget {
  const _ListeningDialog({required this.initial});

  final QuranPlaylistListening? initial;

  @override
  State<_ListeningDialog> createState() => _ListeningDialogState();
}

class _ListeningDialogState extends State<_ListeningDialog> {
  late QuranPlaylistListening _l =
      widget.initial ?? const QuranPlaylistListening();

  String t(String b, String e) => context.isBangla ? b : e;

  Widget _row<T>(
    String label,
    Key key,
    T value,
    List<(T, String)> items,
    ValueChanged<T> onChanged,
  ) {
    final tokens = context.tokens;
    return Row(
      children: [
        Expanded(child: Text(label)),
        DropdownButton<T>(
          key: key,
          value: value,
          dropdownColor: tokens.bottomSheetBackground,
          items: [
            for (final (v, text) in items)
              DropdownMenuItem<T>(value: v, child: Text(text)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final times = [for (final n in quranRepeatChoices) (n, _times(context, n))];
    return AlertDialog(
      backgroundColor: tokens.bottomSheetBackground,
      title: Text(t('শোনার সেটিং', 'Listening settings')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _row(
              t('প্রতি আয়াত (বার)', 'Each ayah (times)'),
              const Key('listen-ayah'),
              _l.ayahPlays,
              times,
              (v) => setState(() => _l = _l.copyWith(ayahPlays: v)),
            ),
            _row(
              t('আয়াতের পর বিরতি', 'Pause after an ayah'),
              const Key('listen-gap'),
              _l.gap,
              [for (final g in QuranGapMode.values) (g, _gapText(context, g))],
              (v) => setState(() => _l = _l.copyWith(gap: v)),
            ),
            _row(
              t('পুরো প্লেলিস্ট (বার)', 'Whole playlist (times)'),
              const Key('listen-playlist'),
              _l.playlistPlays,
              times,
              (v) => setState(() => _l = _l.copyWith(playlistPlays: v)),
            ),
            _row<double?>(
              t('গতি', 'Speed'),
              const Key('listen-speed'),
              _l.speed,
              [
                (null, t('প্লেয়ারের মতো', 'As the player')),
                for (final v in quranSpeedChoices) (v, '${context.qn(v)}x'),
              ],
              (v) => setState(
                () => _l = v == null
                    ? _l.copyWith(clearSpeed: true)
                    : _l.copyWith(speed: v),
              ),
            ),
            _row(
              t('শুরু', 'Start'),
              const Key('listen-start'),
              _l.start,
              [
                (
                  QuranPlaylistStart.beginning,
                  t('শুরু থেকে', 'From the start'),
                ),
                (
                  QuranPlaylistStart.lastPlace,
                  t('যেখানে থেমেছিল', 'Where it stopped'),
                ),
              ],
              (v) => setState(() => _l = _l.copyWith(start: v)),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.initial != null)
          TextButton(
            key: const Key('listen-clear'),
            onPressed: () =>
                Navigator.pop(context, const _ListeningResult(null)),
            child: Text(t('সেটিং মুছুন', 'Remove settings')),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t('বাতিল', 'Cancel')),
        ),
        TextButton(
          key: const Key('listen-save'),
          onPressed: () => Navigator.pop(context, _ListeningResult(_l)),
          child: Text(t('সংরক্ষণ', 'Save')),
        ),
      ],
    );
  }
}
