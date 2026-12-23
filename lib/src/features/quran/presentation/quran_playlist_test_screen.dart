import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../data/quran_playlist_store.dart';
import '../data/quran_repository.dart';
import '../domain/quran_models.dart';
import '../domain/quran_playlist.dart';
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
    QuranPlaylistError.newerData =>
      bn
          ? 'নতুন ভার্সনের অ্যাপে সংরক্ষিত, এখানে বদলানো যাবে না'
          : 'Saved by a newer app version; read only here',
  };
}

class QuranPlaylistTestScreen extends ConsumerWidget {
  const QuranPlaylistTestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                  ? 'অ্যাপ বন্ধ করে আবার খুললেও প্লেলিস্ট থাকা উচিত। শোনা পরের ধাপে।'
                  : 'Playlists should stay after a restart. Listening comes in the next phase.',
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
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: p.entries.length,
              onReorder: (from, to) => _run(
                context,
                () => store.moveEntry(p.id, from, to > from ? to - 1 : to),
              ),
              itemBuilder: (_, i) {
                final e = p.entries[i];
                return ListTile(
                  key: Key('entry-${e.id}'),
                  leading: Text(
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
                        onPressed: () =>
                            _run(context, () => store.removeEntry(p.id, e.id)),
                      ),
                      const SizedBox(width: 32),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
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
