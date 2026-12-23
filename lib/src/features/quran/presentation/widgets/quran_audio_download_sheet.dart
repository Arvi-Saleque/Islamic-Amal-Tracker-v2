import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/quran_audio_downloads.dart';
import '../../data/quran_audio_library.dart';
import '../../data/quran_audio_prefs.dart';
import '../../data/quran_audio_saved.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_audio.dart';
import '../../domain/quran_audio_files.dart';
import '../../domain/quran_models.dart';
import '../quran_audio_ui_common.dart';
import '../quran_l10n.dart';
import 'quran_audio_control_sheets.dart';
import 'quran_look.dart';

/// Audio UI batch 4, Scene 13 (docs/notes/quran-audio-ui.md): what to
/// download (the ayah playing, the range, the surah or the whole Quran),
/// in which quality, and how much is already on the phone. Adding a
/// download never touches playback.
///
/// [onOpenDownloads] opens the Downloads page from the snackbar;
/// [onPlayOffline] plays the chosen range when all of it is already here.
Future<void> showQuranAudioDownloadSheet(
  BuildContext context, {
  required String reciterId,
  required QuranAudioQuality quality,
  required QuranRange range,
  QuranRef? current,
  VoidCallback? onOpenDownloads,
  void Function(QuranRange range, QuranAudioQuality quality)? onPlayOffline,
}) => showQuranAudioSheet<void>(
  context,
  (_) => QuranAudioDownloadSetup(
    reciterId: reciterId,
    quality: quality,
    range: range,
    current: current,
    onOpenDownloads: onOpenDownloads,
    onPlayOffline: onPlayOffline,
  ),
);

class QuranAudioDownloadSetup extends ConsumerStatefulWidget {
  const QuranAudioDownloadSetup({
    required this.reciterId,
    required this.quality,
    required this.range,
    this.current,
    this.onOpenDownloads,
    this.onPlayOffline,
    super.key,
  });

  final String reciterId;
  final QuranAudioQuality quality;
  final QuranRange range;
  final QuranRef? current;
  final VoidCallback? onOpenDownloads;
  final void Function(QuranRange range, QuranAudioQuality quality)?
  onPlayOffline;

  @override
  ConsumerState<QuranAudioDownloadSetup> createState() =>
      _QuranAudioDownloadSetupState();
}

typedef _Preview = ({int total, int onPhone, int estimate});

class _QuranAudioDownloadSetupState
    extends ConsumerState<QuranAudioDownloadSetup> {
  late QuranAudioDownloadKind _kind = widget.range.isOneSurah
      ? (widget.range.start == widget.range.end
            ? QuranAudioDownloadKind.ayah
            : QuranAudioDownloadKind.range)
      : QuranAudioDownloadKind.range;
  late QuranAudioQuality _quality = widget.quality;
  Future<_Preview>? _preview;
  String _previewFor = '';
  bool _adding = false;

  QuranRange _rangeOf(QuranData data, QuranAudioDownloadKind kind) =>
      switch (kind) {
        QuranAudioDownloadKind.ayah => QuranRange(
          widget.current ?? widget.range.start,
          widget.current ?? widget.range.start,
        ),
        // The sheet never offers a playlist (Playlist Phase 04).
        QuranAudioDownloadKind.range ||
        QuranAudioDownloadKind.playlist => widget.range,
        QuranAudioDownloadKind.surah => quranSurahRange(
          data,
          (widget.current ?? widget.range.start).surah,
        ),
        QuranAudioDownloadKind.quran => quranWholeRange(data),
      };

  Future<_Preview> _previewOf(
    QuranAudioDownloadManager downloads,
    QuranRange r,
  ) {
    final id = '${r.start}|${r.end}|${_quality.kbps}';
    if (id != _previewFor || _preview == null) {
      _previewFor = id;
      _preview = downloads.preview(
        reciterId: widget.reciterId,
        quality: _quality,
        start: r.start,
        end: r.end,
      );
    }
    return _preview!;
  }

  Future<void> _add(
    QuranData data,
    QuranAudioLibrary lib,
    QuranRange r,
    _Preview p,
  ) async {
    if (_adding) return;
    final l10n = AppLocalizations.of(context);
    if (_kind == QuranAudioDownloadKind.quran) {
      final missing = p.total - p.onPhone;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l10n.quranDlQuranConfirmTitle),
          content: Text(
            l10n.quranDlQuranConfirmBody(
              context.qn(missing),
              quranAudioSize(context, p.estimate),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l10n.quranDlCancel),
            ),
            TextButton(
              key: const Key('dl-quran-confirm'),
              onPressed: () => Navigator.pop(c, true),
              child: Text(l10n.quranDlConfirm),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => _adding = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final nav = Navigator.of(context);
    try {
      await lib.downloads.add(
        kind: _kind,
        reciterId: widget.reciterId,
        quality: _quality,
        start: r.start,
        end: r.end,
      );
      await ref
          .read(quranAudioSavedStoreProvider)
          .add(
            QuranAudioSavedRange(
              reciterId: widget.reciterId,
              quality: _quality,
              start: r.start,
              end: r.end,
              kind: _kind,
              savedAt: DateTime.now(),
            ),
          );
      ref.invalidate(quranAudioSavedProvider);
      ref.invalidate(quranAudioDownloadedProvider);
      if (nav.canPop()) nav.pop();
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.quranDlStarted),
            action: widget.onOpenDownloads == null
                ? null
                : SnackBarAction(
                    label: l10n.quranDlSeeDownloads,
                    onPressed: widget.onOpenDownloads!,
                  ),
          ),
        );
    } on Object {
      if (mounted) setState(() => _adding = false);
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.quranDlFailed)));
    }
  }

  String _kindLabel(QuranData data, QuranAudioDownloadKind kind) {
    final l10n = AppLocalizations.of(context);
    final r = _rangeOf(data, kind);
    return switch (kind) {
      QuranAudioDownloadKind.ayah => l10n.quranDlOnlyAyah(
        context.qn(r.start.ayah),
      ),
      QuranAudioDownloadKind.range || QuranAudioDownloadKind.playlist =>
        widget.range.isOneSurah
            ? l10n.quranDlThisRange(
                context.qn(r.start.ayah),
                context.qn(r.end.ayah),
              )
            : context.rangeLabel(r),
      QuranAudioDownloadKind.surah => l10n.quranDlWholeSurah(
        context.surahName(r.start.surah),
      ),
      QuranAudioDownloadKind.quran => l10n.quranDlWholeQuran,
    };
  }

  String _kindDetail(QuranData data, QuranAudioDownloadKind kind) {
    final l10n = AppLocalizations.of(context);
    final r = _rangeOf(data, kind);
    return switch (kind) {
      QuranAudioDownloadKind.quran => l10n.quranDlSurahCount(
        context.qn(QuranData.surahCount),
      ),
      QuranAudioDownloadKind.ayah => context.surahName(r.start.surah),
      _ => l10n.quranDlAyahs(
        context.qn(data.indexOf(r.end) - data.indexOf(r.start) + 1),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(quranDataProvider).value;
    final libAsync = ref.watch(quranAudioLibraryProvider);
    final lib = libAsync.value;
    final kinds = [
      if (widget.current != null || widget.range.start == widget.range.end)
        QuranAudioDownloadKind.ayah,
      if (widget.range.start != widget.range.end) QuranAudioDownloadKind.range,
      QuranAudioDownloadKind.surah,
      QuranAudioDownloadKind.quran,
    ];
    if (!kinds.contains(_kind)) _kind = kinds.first;
    final qualities = quranAudioQualitiesFor(widget.reciterId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuranAudioSheetHead(
          icon: Icons.download_rounded,
          title: l10n.quranDlSetupTitle,
          subtitle: quranReciterName(context, widget.reciterId),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (data == null || libAsync.isLoading)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (lib == null)
          Text(
            l10n.quranDlNoStorage,
            key: const Key('dl-no-storage'),
            style: theme.textTheme.bodyLarge?.copyWith(
              color: tokens.textSecondary,
            ),
          )
        else ...[
          for (final k in kinds)
            _KindRow(
              key: Key('dl-kind-${k.name}'),
              title: _kindLabel(data, k),
              detail: _kindDetail(data, k),
              selected: k == _kind,
              onTap: () => setState(() => _kind = k),
            ),
          if (qualities.length > 1) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                for (final q in qualities) ...[
                  if (q != qualities.first)
                    const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: QuranAudioOption(
                      key: Key('dl-quality-${q.kbps}'),
                      label: l10n.quranAudioKbps(context.qn(q.kbps)),
                      selected: q == _quality,
                      onTap: () => setState(() => _quality = q),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          _summary(context, data, lib),
        ],
      ],
    );
  }

  Widget _summary(BuildContext context, QuranData data, QuranAudioLibrary lib) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final r = _rangeOf(data, _kind);
    return FutureBuilder<_Preview>(
      future: _previewOf(lib.downloads, r),
      builder: (context, snap) {
        final p = snap.data;
        if (p == null) {
          return Text(
            snap.hasError ? l10n.quranDlFailed : l10n.quranDlCounting,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
            ),
          );
        }
        final fresh = p.total - p.onPhone;
        final all = fresh <= 0;
        final large =
            p.estimate >= QuranAudioDownloadManager.largeBytes ||
            _kind == QuranAudioDownloadKind.quran;
        final ayahs = data.indexOf(r.end) - data.indexOf(r.start) + 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              key: const Key('dl-summary'),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: tokens.quranSoft,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    all
                        ? l10n.quranDlAllHere
                        : l10n.quranDlHaveNew(
                            context.qn(p.onPhone),
                            context.qn(fresh),
                          ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (!all)
                    Text(
                      l10n.quranDlAboutSize(
                        quranAudioSize(context, p.estimate),
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            if (!all && large) ...[
              const SizedBox(height: AppSpacing.sm),
              _Note(
                key: const Key('dl-large'),
                icon: Icons.info_outline_rounded,
                text: l10n.quranDlLarge,
              ),
            ],
            if (!all && lib.downloads.wifiOnly) ...[
              const SizedBox(height: AppSpacing.sm),
              _Note(icon: Icons.wifi_rounded, text: l10n.quranDlWifiOnly),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (all)
              FilledButton.icon(
                key: const Key('dl-play-offline'),
                style: _buttonStyle(context),
                onPressed: widget.onPlayOffline == null
                    ? null
                    : () {
                        Navigator.of(context).pop();
                        widget.onPlayOffline!(r, _quality);
                      },
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(l10n.quranDlPlayOffline),
              )
            else
              FilledButton.icon(
                key: const Key('dl-start'),
                style: _buttonStyle(context),
                onPressed: _adding ? null : () => _add(data, lib, r, p),
                icon: _adding
                    ? SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: tokens.quranOnAccent,
                        ),
                      )
                    : const Icon(Icons.download_rounded),
                label: Text(l10n.quranDlStart(context.qn(ayahs))),
              ),
          ],
        );
      },
    );
  }
}

ButtonStyle _buttonStyle(BuildContext context) {
  final tokens = context.tokens;
  return FilledButton.styleFrom(
    backgroundColor: tokens.quranAccent,
    foregroundColor: tokens.quranOnAccent,
    disabledBackgroundColor: tokens.cardBackgroundSoft,
    disabledForegroundColor: tokens.textMuted,
    minimumSize: const Size.fromHeight(52),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
  );
}

class _KindRow extends StatelessWidget {
  const _KindRow({
    required this.title,
    required this.detail,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String title;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? tokens.quranSoft : tokens.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: BorderSide(
              color: selected ? tokens.quranAccent : tokens.borderColor,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.card),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected ? tokens.quranInk : tokens.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      detail,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: tokens.textSecondary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
        ),
      ],
    );
  }
}
