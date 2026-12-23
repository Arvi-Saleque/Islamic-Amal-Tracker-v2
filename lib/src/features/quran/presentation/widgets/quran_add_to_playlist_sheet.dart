import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_playlist_import.dart';
import '../../data/quran_playlist_store.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_playlist.dart';
import '../quran_l10n.dart';
import '../quran_playlist_screen.dart';
import 'quran_look.dart';
import 'quran_playlist_parts.dart';

/// "প্লেলিস্টে যোগ করুন" (Playlist Phase 06): [what] (an ayah, a surah, a
/// range, chosen bookmarks or a collection) into a saved playlist, or
/// into a new one named here. Everything is added at once, at the end, in
/// its order; one tap sent twice adds once; nothing is written if the
/// account changes meanwhile. Only references are saved: never a
/// bookmark's label, a note or a collection's name.
Future<void> showQuranAddToPlaylistSheet(
  BuildContext context, {
  required String what,
  required List<QuranPlaylistTarget> targets,
}) async {
  if (targets.isEmpty) return;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final l10n = AppLocalizations.of(context);
  final done = await showAppBottomSheet<QuranPlaylist>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: context.tokens.pageBackground,
    builder: (_) => QuranAddToPlaylistSheet(what: what, targets: targets),
  );
  if (done == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.quranPlaylistItemAdded(done.name)),
        action: SnackBarAction(
          label: l10n.quranPlaylistOpen,
          onPressed: () => unawaited(
            navigator.push(
              MaterialPageRoute<void>(
                builder: (_) => QuranPlaylistScreen(id: done.id),
              ),
            ),
          ),
        ),
      ),
    );
}

class QuranAddToPlaylistSheet extends ConsumerStatefulWidget {
  const QuranAddToPlaylistSheet({
    required this.what,
    required this.targets,
    super.key,
  });

  final String what;
  final List<QuranPlaylistTarget> targets;

  @override
  ConsumerState<QuranAddToPlaylistSheet> createState() =>
      _QuranAddToPlaylistSheetState();
}

class _QuranAddToPlaylistSheetState
    extends ConsumerState<QuranAddToPlaylistSheet> {
  /// One per sheet: a second tap adds nothing more.
  final _requestId = const Uuid().v4();
  String? _busyId;

  bool Function() _sameAccount() {
    final start = ref.read(quranAccountKeyProvider);
    return () => ref.read(quranAccountKeyProvider) == start;
  }

  Future<void> _addTo(QuranPlaylist p) async {
    if (_busyId != null) return;
    setState(() => _busyId = p.id);
    final ok = await quranPlaylistRun(
      context,
      () => ref
          .read(quranPlaylistStoreProvider)
          .addEntries(
            p.id,
            widget.targets,
            requestId: _requestId,
            stillSameAccount: _sameAccount(),
          ),
    );
    if (!mounted) return;
    if (ok == null) {
      setState(() => _busyId = null);
      return;
    }
    Navigator.of(context).pop(p);
  }

  Future<void> _new() async {
    if (_busyId != null) return;
    final l10n = AppLocalizations.of(context);
    final same = _sameAccount();
    final made = await showQuranPlaylistNameDialog<QuranPlaylist>(
      context,
      title: l10n.quranPlaylistNew,
      action: l10n.quranPlaylistNew,
      save: (name) => ref
          .read(quranPlaylistStoreProvider)
          .createPlaylistWith(
            name,
            widget.targets,
            requestId: _requestId,
            stillSameAccount: same,
          ),
    );
    if (made != null && mounted) Navigator.of(context).pop(made);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final list = ref.watch(quranPlaylistsProvider).value;
    final data = ref.watch(quranDataProvider).value;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        0,
        tokens.pagePadding,
        AppSpacing.lg,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.quranPlaylistAddTo,
              style: theme.textTheme.titleLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.what,
              key: const Key('add-to-playlist-what'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              key: const Key('add-to-playlist-new'),
              onPressed: _busyId == null ? () => unawaited(_new()) : null,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                backgroundColor: tokens.quranSoft,
                foregroundColor: tokens.textPrimary,
                side: BorderSide(color: tokens.quranAccent),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                textStyle: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              icon: Icon(Icons.add_rounded, color: tokens.quranInk, size: 28),
              label: Text(l10n.quranPlaylistNew),
            ),
            const SizedBox(height: AppSpacing.md),
            if (list == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: list.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, i) {
                    final p = list[i];
                    final busy = _busyId == p.id;
                    return Material(
                      color: tokens.cardBackground,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(color: tokens.borderColor),
                      ),
                      child: InkWell(
                        key: Key('add-to-playlist-${p.id}'),
                        borderRadius: BorderRadius.circular(18),
                        onTap: _busyId == null
                            ? () => unawaited(_addTo(p))
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              const QuranPlaylistTile(size: 44),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            color: tokens.textPrimary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    Text(
                                      p.entries.isEmpty
                                          ? l10n.quranPlaylistNoItems
                                          : quranPlaylistMetaLine(
                                              context,
                                              p,
                                              data,
                                            ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: tokens.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              if (busy)
                                SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: tokens.quranInk,
                                  ),
                                )
                              else
                                Icon(
                                  Icons.playlist_add_rounded,
                                  color: tokens.quranInk,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// [refs] as one-ayah targets, the words for the sheet, and opens it.
Future<void> showQuranAddAyahsToPlaylist(
  BuildContext context,
  List<QuranRef> refs,
) {
  final l10n = AppLocalizations.of(context);
  final what = refs.length == 1
      ? context.surahAyahLabel(refs.single)
      : l10n.quranAyahCount(context.qn(refs.length));
  return showQuranAddToPlaylistSheet(
    context,
    what: what,
    targets: [for (final r in refs) QuranPlaylistTarget.ayah(r)],
  );
}
