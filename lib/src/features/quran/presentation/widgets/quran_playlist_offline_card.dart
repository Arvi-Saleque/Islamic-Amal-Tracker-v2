import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/quran_playlist_downloads.dart';
import '../../domain/quran_playlist.dart';
import '../quran_audio_ui_common.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';
import 'quran_playlist_parts.dart';

/// "অফলাইনে শোনা" on a playlist's page (Playlist Phase 06, from Phase
/// 04): whether its recitation is on the phone, and download, pause,
/// resume, retry, cancel and remove. Files are shared with every other
/// download; removing keeps what anything else needs. It refreshes when
/// the download's state or file count changes, never on each byte.
class QuranPlaylistOfflineCard extends ConsumerStatefulWidget {
  const QuranPlaylistOfflineCard({required this.playlist, super.key});

  final QuranPlaylist playlist;

  @override
  ConsumerState<QuranPlaylistOfflineCard> createState() =>
      _QuranPlaylistOfflineCardState();
}

class _QuranPlaylistOfflineCardState
    extends ConsumerState<QuranPlaylistOfflineCard> {
  QuranPlaylistDownloads? _d;
  QuranPlaylistDownloadSummary? _s;
  bool _noStorage = false;
  bool _busy = false;
  String _seen = '';

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void didUpdateWidget(covariant QuranPlaylistOfflineCard old) {
    super.didUpdateWidget(old);
    if (!identical(old.playlist, widget.playlist)) unawaited(_refresh());
  }

  @override
  void dispose() {
    _d?.manager.removeListener(_onManager);
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final d = await ref.read(quranPlaylistDownloadsProvider.future);
      if (!mounted) return;
      _d = d;
      d.manager.addListener(_onManager);
      await _refresh();
    } on Object {
      if (mounted) setState(() => _noStorage = true);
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
        '${d.manager.wait}';
    if (seen == _seen) return;
    _seen = seen;
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final d = _d;
    if (d == null) return;
    try {
      final s = await d.summary(widget.playlist);
      if (mounted) setState(() => _s = s);
    } on Object {
      if (mounted) setState(() => _noStorage = true);
    }
  }

  Future<void> _act(Future<void> Function(QuranPlaylistDownloads d) f) async {
    final d = _d;
    if (d == null || _busy) return;
    setState(() => _busy = true);
    try {
      await f(d);
    } on Object {
      if (mounted) {
        quranPlaylistSnack(
          context,
          AppLocalizations.of(context).quranDlDeleteFailed,
        );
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
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final ok = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (c) => AlertDialog(
        title: Text(l10n.quranPlaylistDlRemoveTitle),
        content: Text(
          [
            if (plan.remove.isEmpty)
              l10n.quranPlaylistDlRemoveNothing
            else
              l10n.quranPlaylistDlRemoveBody(
                c.qn(plan.remove.length),
                quranAudioSize(c, plan.bytes),
              ),
            if (plan.keep.isNotEmpty && plan.remove.isNotEmpty)
              l10n.quranPlaylistDlRemoveKeep(c.qn(plan.keep.length)),
          ].join('\n\n'),
          key: const Key('playlist-dl-remove-plan'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            key: const Key('playlist-dl-remove-yes'),
            onPressed: () => Navigator.of(c).pop(true),
            style: TextButton.styleFrom(foregroundColor: tokens.dangerColor),
            child: Text(l10n.quranDlDeleteYes),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _act((d) => d.removeDownload(widget.playlist));
    if (mounted) quranPlaylistSnack(context, l10n.quranPlaylistDlRemoved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final s = _s;

    Widget frame(List<Widget> children) => Container(
      key: const Key('playlist-offline'),
      padding: EdgeInsets.all(tokens.cardPadding),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );

    final title = Row(
      children: [
        Icon(
          s?.offlineReady == true
              ? Icons.offline_pin_rounded
              : Icons.download_for_offline_outlined,
          color: tokens.quranInk,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            l10n.quranPlaylistOffline,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );

    if (_noStorage) {
      return frame([
        title,
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.quranPlaylistDlNoStorage,
          key: const Key('playlist-dl-status'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
          ),
        ),
      ]);
    }
    if (s == null) {
      return frame([
        title,
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            minHeight: 6,
            color: tokens.quranAccent,
            backgroundColor: tokens.progressTrack,
          ),
        ),
      ]);
    }
    if (s.keys.isEmpty) return const SizedBox.shrink();

    final job = s.job;
    final status = switch (s.status) {
      QuranPlaylistDownloadStatus.notDownloaded => l10n.quranPlaylistDlNot,
      QuranPlaylistDownloadStatus.partial => l10n.quranPlaylistDlPartial(
        context.qn(s.presentFiles),
        context.qn(s.uniqueFiles),
      ),
      QuranPlaylistDownloadStatus.queued => l10n.quranPlaylistDlQueued,
      QuranPlaylistDownloadStatus.downloading =>
        l10n.quranPlaylistDlDownloading(
          context.qn(job?.doneFiles ?? s.presentFiles),
          context.qn(job?.keys.length ?? s.uniqueFiles),
        ),
      QuranPlaylistDownloadStatus.paused => l10n.quranPlaylistDlPaused,
      QuranPlaylistDownloadStatus.offlineReady => l10n.quranPlaylistDlReady,
      QuranPlaylistDownloadStatus.missingNew => l10n.quranPlaylistDlMissingNew(
        context.qn(s.missingFiles),
      ),
      QuranPlaylistDownloadStatus.failed => l10n.quranPlaylistDlFailed,
    };
    final running =
        s.status == QuranPlaylistDownloadStatus.downloading ||
        s.status == QuranPlaylistDownloadStatus.queued;
    final progress = job != null && job.keys.isNotEmpty
        ? job.doneFiles / job.keys.length
        : s.uniqueFiles == 0
        ? 0.0
        : s.presentFiles / s.uniqueFiles;
    final size = quranAudioSize(context, s.estimatedMissingBytes);

    ButtonStyle filled() => FilledButton.styleFrom(
      backgroundColor: tokens.quranAccent,
      foregroundColor: tokens.quranOnAccent,
      minimumSize: const Size(0, 48),
    );
    ButtonStyle outlined() => OutlinedButton.styleFrom(
      foregroundColor: tokens.textPrimary,
      minimumSize: const Size(0, 48),
      side: BorderSide(color: tokens.borderColor),
    );

    final actions = <Widget>[
      if (s.status == QuranPlaylistDownloadStatus.notDownloaded ||
          s.status == QuranPlaylistDownloadStatus.partial ||
          s.status == QuranPlaylistDownloadStatus.missingNew)
        FilledButton.icon(
          key: const Key('playlist-dl-download'),
          onPressed: _busy
              ? null
              : () => _act((d) => d.download(widget.playlist)),
          style: filled(),
          icon: const Icon(Icons.download_rounded),
          label: Text(
            s.presentFiles == 0
                ? l10n.quranPlaylistDlDownload(size)
                : l10n.quranPlaylistDlDownloadRest(size),
          ),
        ),
      if (running)
        OutlinedButton.icon(
          key: const Key('playlist-dl-pause'),
          onPressed: _busy ? null : () => _act((d) => d.pause(widget.playlist)),
          style: outlined(),
          icon: const Icon(Icons.pause_rounded),
          label: Text(l10n.quranDlPause),
        ),
      if (s.status == QuranPlaylistDownloadStatus.paused)
        FilledButton.icon(
          key: const Key('playlist-dl-resume'),
          onPressed: _busy
              ? null
              : () => _act((d) => d.resume(widget.playlist)),
          style: filled(),
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(l10n.quranDlResume),
        ),
      if (s.status == QuranPlaylistDownloadStatus.failed)
        FilledButton.icon(
          key: const Key('playlist-dl-retry'),
          onPressed: _busy ? null : () => _act((d) => d.retry(widget.playlist)),
          style: filled(),
          icon: const Icon(Icons.refresh_rounded),
          label: Text(l10n.quranDlRetry),
        ),
      if (job != null)
        OutlinedButton(
          key: const Key('playlist-dl-cancel'),
          onPressed: _busy
              ? null
              : () => _act((d) => d.cancel(widget.playlist)),
          style: outlined(),
          child: Text(l10n.quranDlCancelJob),
        ),
    ];

    return frame([
      title,
      const SizedBox(height: AppSpacing.xs),
      Text(
        status,
        key: const Key('playlist-dl-status'),
        style: theme.textTheme.bodyMedium?.copyWith(
          color: s.status == QuranPlaylistDownloadStatus.failed
              ? tokens.readableOn(tokens.dangerColor, tokens.cardBackground)
              : tokens.textSecondary,
        ),
      ),
      if (s.status != QuranPlaylistDownloadStatus.notDownloaded) ...[
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            minHeight: 6,
            color: tokens.quranAccent,
            backgroundColor: tokens.progressTrack,
          ),
        ),
      ],
      if (s.storedBytes > 0) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.quranPlaylistDlOnPhone(quranAudioSize(context, s.storedBytes)),
          style: theme.textTheme.bodySmall?.copyWith(
            color: tokens.textSecondary,
          ),
        ),
      ],
      if (actions.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: actions,
        ),
      ],
      if (s.presentFiles > 0 && job == null)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('playlist-dl-remove'),
            onPressed: _busy ? null : () => unawaited(_remove()),
            style: TextButton.styleFrom(
              foregroundColor: tokens.readableOn(
                tokens.dangerColor,
                tokens.cardBackground,
              ),
            ),
            icon: const Icon(Icons.delete_outline_rounded),
            label: Text(l10n.quranDlDelete),
          ),
        ),
    ]);
  }
}
