import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/chips/premium_segmented_control.dart';
import '../data/quran_audio_downloads.dart';
import '../data/quran_audio_library.dart';
import '../data/quran_audio_prefs.dart';
import '../data/quran_audio_saved.dart';
import '../data/quran_audio_service.dart';
import '../data/quran_playlist_downloads.dart';
import '../data/quran_repository.dart';
import '../domain/quran_audio.dart';
import '../domain/quran_audio_files.dart';
import '../domain/quran_models.dart';
import '../domain/quran_search.dart';
import 'quran_audio_player_screen.dart';
import 'quran_audio_ui_common.dart';
import 'quran_l10n.dart';
import 'widgets/quran_audio_control_sheets.dart';
import 'widgets/quran_look.dart';

/// Audio UI batch 4 (docs/notes/quran-audio-ui.md): the Downloads page
/// with what is downloading (Scene 14) and what is saved (Scene 15), a
/// saved recitation's sheet (16), the storage page (17) and the delete
/// question (18). Built on the Phase 2 download manager; nothing here
/// runs in the background on its own.

Future<void> openQuranAudioDownloads(
  BuildContext context, {
  bool saved = false,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<void>(
    builder: (_) => QuranAudioDownloadsScreen(saved: saved),
  ),
);

/// The storage page. Opened from the Downloads page ([fromDownloads]),
/// "see downloads" goes back there (the result true asks for its saved
/// tab) instead of stacking a second one.
Future<bool?> openQuranAudioStoragePage(
  BuildContext context, {
  bool fromDownloads = false,
}) => Navigator.of(context, rootNavigator: true).push<bool>(
  MaterialPageRoute<bool>(
    builder: (_) => QuranAudioStoragePage(fromDownloads: fromDownloads),
  ),
);

/// The title of a saved range or a download: "আল-বাকারা · আয়াত ৩০–৪০".
String quranAudioRangeTitle(
  BuildContext context,
  QuranData data,
  QuranRange range,
  QuranAudioDownloadKind kind,
) {
  final l10n = AppLocalizations.of(context);
  if (kind == QuranAudioDownloadKind.quran) return l10n.quranDlWholeQuran;
  // A playlist's files (Playlist Phase 04): never its name.
  if (kind == QuranAudioDownloadKind.playlist) return l10n.quranDlPlaylist;
  if (!range.isOneSurah) return context.rangeLabel(range);
  final s = range.start.surah;
  final whole =
      range.start.ayah == 1 && range.end.ayah == data.surah(s).ayahCount;
  final part = whole
      ? l10n.quranDlWholeSurahShort
      : range.start == range.end
      ? l10n.quranDlPickAyah(context.qn(range.start.ayah))
      : quranAyahsLabel(context, range);
  return '${context.surahName(s)} · $part';
}

String _setLine(BuildContext context, String reciterId, QuranAudioQuality q) =>
    AppLocalizations.of(context).quranDlSavedRow(
      quranReciterName(context, reciterId),
      AppLocalizations.of(context).quranAudioKbps(context.qn(q.kbps)),
    );

void _say(BuildContext context, String text) =>
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

/// The page frame: back, title, an optional action, then [children].
class _Page extends StatelessWidget {
  const _Page({required this.title, required this.children, this.action});

  final String title;
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.pagePadding - AppSpacing.sm,
                AppSpacing.sm,
                tokens.pagePadding - AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.quranBack,
                    onPressed: () => Navigator.of(context).maybePop(),
                    color: tokens.textPrimary,
                    icon: const BackButtonIcon(),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  ?action,
                ],
              ),
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Scenes 14 and 15.
class QuranAudioDownloadsScreen extends ConsumerStatefulWidget {
  const QuranAudioDownloadsScreen({this.saved = false, super.key});

  final bool saved;

  @override
  ConsumerState<QuranAudioDownloadsScreen> createState() =>
      _QuranAudioDownloadsScreenState();
}

class _QuranAudioDownloadsScreenState
    extends ConsumerState<QuranAudioDownloadsScreen> {
  late bool _saved = widget.saved;

  Future<void> _openStorage() async {
    final showSaved = await openQuranAudioStoragePage(
      context,
      fromDownloads: true,
    );
    if (showSaved == true && mounted) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final libAsync = ref.watch(quranAudioLibraryProvider);
    return _Page(
      title: l10n.quranDlPageTitle,
      action: IconButton(
        key: const Key('dl-page-settings'),
        tooltip: l10n.quranDlSettings,
        onPressed: () => unawaited(_openStorage()),
        color: tokens.textPrimary,
        icon: const Icon(Icons.settings_outlined),
      ),
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: PremiumSegmentedControl<bool>(
            key: const Key('dl-tabs'),
            value: _saved,
            accent: tokens.quranAccent,
            options: [
              PremiumSegmentedOption(
                value: false,
                label: l10n.quranDlTabActive,
              ),
              PremiumSegmentedOption(value: true, label: l10n.quranDlTabSaved),
            ],
            onChanged: (v) => setState(() => _saved = v),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: libAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => _Empty(text: l10n.quranDlNoStorage),
            data: (lib) => _saved
                ? const _SavedTab()
                : _ActiveTab(downloads: lib.downloads),
          ),
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(tokens.pagePadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_download_outlined,
              size: 56,
              color: tokens.textMuted,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: tokens.textSecondary),
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(tokens.cardRadius);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: tokens.borderColor),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: child,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Scene 14

class _ActiveTab extends ConsumerWidget {
  const _ActiveTab({required this.downloads});

  final QuranAudioDownloadManager downloads;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final data = ref.watch(quranDataProvider).value;
    unawaited(downloads.open());
    return ListenableBuilder(
      listenable: downloads,
      builder: (context, _) {
        final jobs = downloads.jobs;
        final running = {for (final r in downloads.running) r.key.id};
        final anyDone = jobs.any((j) => j.status == QuranAudioJobStatus.done);
        final open = jobs.any((j) => j.status != QuranAudioJobStatus.done);
        final waitText = open
            ? switch (downloads.wait) {
                QuranAudioWait.none => null,
                QuranAudioWait.offline => l10n.quranDlOffline,
                QuranAudioWait.waitingWifi => l10n.quranDlWaitWifi,
                QuranAudioWait.storageFull => l10n.quranDlStorageFull,
              }
            : null;
        return ListView(
          padding: EdgeInsets.fromLTRB(
            tokens.pagePadding,
            0,
            tokens.pagePadding,
            AppSpacing.xl,
          ),
          children: [
            if (waitText != null)
              _Banner(
                key: const Key('dl-wait'),
                icon: downloads.wait == QuranAudioWait.storageFull
                    ? Icons.sd_card_alert_outlined
                    : Icons.cloud_off_rounded,
                text: waitText,
                warn: downloads.wait == QuranAudioWait.storageFull,
              ),
            if (jobs.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xxl),
                child: _Empty(text: l10n.quranDlNoActive),
              )
            else if (data != null)
              for (final job in jobs)
                _JobCard(
                  key: Key('dl-job-${job.id}'),
                  job: job,
                  data: data,
                  downloads: downloads,
                  fetching: job.keys.any((k) => running.contains(k.id)),
                ),
            if (anyDone)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  key: const Key('dl-clear-done'),
                  onPressed: () => unawaited(downloads.clearFinished()),
                  child: Text(l10n.quranDlClearDone),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: tokens.textMuted,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.quranDlAppClosed,
                    key: const Key('dl-app-closed'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: tokens.textMuted),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.text,
    this.warn = false,
    super.key,
  });

  final IconData icon;
  final String text;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = warn ? tokens.warningColor : tokens.infoColor;
    final bg = Color.lerp(tokens.cardBackground, color, 0.12)!;
    final ink = tokens.readableOn(color, bg);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: ink),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({
    required this.job,
    required this.data,
    required this.downloads,
    required this.fetching,
    super.key,
  });

  final QuranAudioJob job;
  final QuranData data;
  final QuranAudioDownloadManager downloads;
  final bool fetching;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final status = job.status;
    final total = math.max(job.totalFiles, 1);
    final value = (job.doneFiles / total).clamp(0.0, 1.0);
    final percent = context.qn((value * 100).floor());
    final (String label, Color color) = switch (status) {
      QuranAudioJobStatus.done => (l10n.quranDlDone, tokens.successColor),
      QuranAudioJobStatus.paused => (l10n.quranDlPaused, tokens.textSecondary),
      QuranAudioJobStatus.failed => (
        l10n.quranDlFailedSome(context.qn(job.failedFiles)),
        tokens.dangerColor,
      ),
      QuranAudioJobStatus.active =>
        fetching
            ? ('$percent%', tokens.quranInk)
            : (l10n.quranDlWaiting, tokens.textSecondary),
    };
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quranAudioRangeTitle(
                        context,
                        data,
                        QuranRange(job.start, job.end),
                        job.kind,
                      ),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _setLine(context, job.reciterId, job.quality),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                label,
                key: const Key('dl-job-status'),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: tokens.readableOn(color, tokens.cardBackground),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 6,
              color: status == QuranAudioJobStatus.done
                  ? tokens.successColor
                  : tokens.quranAccent,
              backgroundColor: tokens.progressTrack,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Text(
                  [
                    l10n.quranDlReady(
                      context.qn(job.doneFiles),
                      context.qn(job.totalFiles),
                    ),
                    if (job.bytes > 0) quranAudioSize(context, job.bytes),
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ),
              if (status == QuranAudioJobStatus.failed)
                TextButton.icon(
                  key: const Key('dl-job-retry'),
                  onPressed: () => unawaited(downloads.retry(job.id)),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.quranDlRetry),
                )
              else if (status == QuranAudioJobStatus.active)
                IconButton(
                  key: const Key('dl-job-pause'),
                  tooltip: l10n.quranDlPause,
                  onPressed: () => unawaited(downloads.pause(job.id)),
                  color: tokens.textPrimary,
                  icon: const Icon(Icons.pause_rounded),
                )
              else if (status == QuranAudioJobStatus.paused)
                IconButton(
                  key: const Key('dl-job-resume'),
                  tooltip: l10n.quranDlResume,
                  onPressed: () => unawaited(downloads.resume(job.id)),
                  color: tokens.textPrimary,
                  icon: const Icon(Icons.play_arrow_rounded),
                ),
              if (status != QuranAudioJobStatus.done)
                IconButton(
                  key: const Key('dl-job-cancel'),
                  tooltip: l10n.quranDlCancelJob,
                  onPressed: () => _cancel(context),
                  color: tokens.textPrimary,
                  icon: const Icon(Icons.close_rounded),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _cancel(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.quranDlCancelJob),
        content: Text(l10n.quranDlCancelKeeps),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l10n.quranDlCancel),
          ),
          TextButton(
            key: const Key('dl-cancel-yes'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l10n.quranDlCancelJob),
          ),
        ],
      ),
    );
    if (ok == true) await downloads.cancel(job.id);
  }
}

// ---------------------------------------------------------------- Scene 15

class _SavedTab extends ConsumerStatefulWidget {
  const _SavedTab();

  @override
  ConsumerState<_SavedTab> createState() => _SavedTabState();
}

class _SavedTabState extends ConsumerState<_SavedTab> {
  final _find = TextEditingController();
  QuranSearch? _search;

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final savedAsync = ref.watch(quranAudioSavedProvider);
    final data = ref.watch(quranDataProvider).value;
    final saved = savedAsync.value;
    if (saved == null || data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (saved.entries.isEmpty) {
      return _Empty(
        text: l10n.quranDlNoSaved,
        action: FilledButton(
          key: const Key('dl-saved-empty-go'),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.quranAccent,
            foregroundColor: tokens.quranOnAccent,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
          child: Text(l10n.quranDlChooseToListen),
        ),
      );
    }
    final q = _find.text.trim();
    final List<QuranAudioSavedEntry> shown;
    if (q.isEmpty) {
      shown = saved.entries;
    } else {
      final search = _search ??= QuranSearch(data);
      final surahs = {for (final s in search.surahsMatching(q)) s.number};
      shown = [
        for (final e in saved.entries)
          if (surahs.any(
            (s) => s >= e.range.start.surah && s <= e.range.end.surah,
          ))
            e,
      ];
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        0,
        tokens.pagePadding,
        AppSpacing.xl,
      ),
      children: [
        _Card(
          key: const Key('dl-storage-row'),
          onTap: () => unawaited(
            openQuranAudioStoragePage(context, fromDownloads: true),
          ),
          child: Row(
            children: [
              Icon(Icons.sd_storage_outlined, color: tokens.quranInk),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  l10n.quranDlStorageRow,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                quranAudioSize(context, saved.downloadBytes),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
            ],
          ),
        ),
        TextField(
          key: const Key('dl-saved-find'),
          controller: _find,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.quranDlSearch,
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: tokens.cardBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
              borderSide: BorderSide(color: tokens.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
              borderSide: BorderSide(color: tokens.borderColor),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              l10n.quranDlNoMatch,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ),
        for (final e in shown)
          _SavedCard(
            key: Key(
              'dl-saved-${e.reciterId}-${e.quality.kbps}-'
              '${e.range.start.surah}:${e.range.start.ayah}-'
              '${e.range.end.surah}:${e.range.end.ayah}',
            ),
            entry: e,
            data: data,
            onTap: () => unawaited(
              showQuranAudioSavedSheet(context, ref, entry: e, state: saved),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off_rounded, size: 18, color: tokens.textMuted),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                l10n.quranDlOfflineFooter,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textMuted,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SavedCard extends StatelessWidget {
  const _SavedCard({
    required this.entry,
    required this.data,
    required this.onTap,
    super.key,
  });

  final QuranAudioSavedEntry entry;
  final QuranData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final have = entry.ayahsOnPhone(data);
    final total = entry.ayahCount(data);
    final full = have >= total;
    return _Card(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tokens.quranSoft,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Icon(Icons.headphones_rounded, color: tokens.quranInk),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quranAudioRangeTitle(context, data, entry.range, entry.kind),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _setLine(context, entry.reciterId, entry.quality),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          full
                              ? Icons.offline_pin_rounded
                              : Icons.downloading_rounded,
                          size: 16,
                          color: full
                              ? tokens.readableOn(
                                  tokens.successColor,
                                  tokens.cardBackground,
                                )
                              : tokens.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            full
                                ? l10n.quranDlReadyOffline
                                : l10n.quranDlSavedPartial(
                                    context.qn(have),
                                    context.qn(total),
                                  ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      quranAudioSize(context, entry.bytes),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Scene 16

/// A saved recitation: play it offline from any of its ayahs, or delete
/// it. Closing the sheet leaves playback alone.
Future<void> showQuranAudioSavedSheet(
  BuildContext context,
  WidgetRef ref, {
  required QuranAudioSavedEntry entry,
  required QuranAudioSavedState state,
}) => showQuranAudioSheet<void>(
  context,
  (sheetContext) => _SavedSheet(
    entry: entry,
    state: state,
    onPlay: (start) async {
      Navigator.of(sheetContext).pop();
      final data = ref.read(quranDataProvider).value;
      if (data == null || !context.mounted) return;
      final plan = planQuranAudio(
        data: data,
        start: start,
        end: entry.range.end,
        reciterId: entry.reciterId,
        quality: entry.quality,
      );
      final ok = await startQuranAudioRange(context, ref, plan);
      if (!ok && context.mounted) {
        _say(context, AppLocalizations.of(context).quranDlCouldNotPlay);
      }
    },
    onDelete: () async {
      Navigator.of(sheetContext).pop();
      if (context.mounted) {
        await confirmQuranAudioDelete(context, ref, entry: entry, state: state);
      }
    },
  ),
);

class _SavedSheet extends ConsumerStatefulWidget {
  const _SavedSheet({
    required this.entry,
    required this.state,
    required this.onPlay,
    required this.onDelete,
  });

  final QuranAudioSavedEntry entry;
  final QuranAudioSavedState state;
  final void Function(QuranRef start) onPlay;
  final VoidCallback onDelete;

  @override
  ConsumerState<_SavedSheet> createState() => _SavedSheetState();
}

class _SavedSheetState extends ConsumerState<_SavedSheet> {
  late QuranRef _start = widget.entry.range.start;
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  /// One step through the range, staying inside it.
  QuranRef _step(QuranData data, int by) {
    final first = data.indexOf(widget.entry.range.start);
    final last = data.indexOf(widget.entry.range.end);
    final i = (data.indexOf(_start) + by).clamp(first, last);
    return data.refAt(i);
  }

  void _typed(QuranData data, String text) {
    final n = int.tryParse(text.trim().isEmpty ? '' : _digits(text));
    if (n == null) return;
    final r = widget.entry.range;
    if (!r.isOneSurah) return;
    final a = n.clamp(r.start.ayah, r.end.ayah);
    setState(() => _start = QuranRef(r.start.surah, a));
  }

  String _digits(String s) {
    const bn = '০১২৩৪৫৬৭৮৯';
    final b = StringBuffer();
    for (final c in s.trim().split('')) {
      final i = bn.indexOf(c);
      b.write(i >= 0 ? '$i' : c);
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(quranDataProvider).value;
    final e = widget.entry;
    if (data == null) return const SizedBox(height: 120);
    final count = e.ayahCount(data);
    final have = e.ayahsOnPhone(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuranAudioSheetHead(
          icon: Icons.headphones_rounded,
          title: quranAudioRangeTitle(context, data, e.range, e.kind),
          subtitle: _setLine(context, e.reciterId, e.quality),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.xs,
          children: [
            _Fact(
              icon: Icons.format_list_numbered_rounded,
              text: l10n.quranDlAyahs(context.qn(count)),
            ),
            _Fact(
              icon: have >= count
                  ? Icons.offline_pin_rounded
                  : Icons.downloading_rounded,
              text: have >= count
                  ? l10n.quranDlReadyOffline
                  : l10n.quranDlPartOffline(
                      context.qn(have),
                      context.qn(count),
                    ),
            ),
            _Fact(
              icon: Icons.sd_storage_outlined,
              text: quranAudioSize(context, e.bytes),
            ),
          ],
        ),
        if (count > 1) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.quranDlPickStart,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (count <= 20 && e.range.isOneSurah)
            QuranAudioChoiceGrid(
              children: [
                for (var a = e.range.start.ayah; a <= e.range.end.ayah; a++)
                  QuranAudioOption(
                    key: Key('dl-start-$a'),
                    label: context.qn(a),
                    semanticLabel: l10n.quranDlPickAyah(context.qn(a)),
                    selected: _start.ayah == a,
                    onTap: () => setState(
                      () => _start = QuranRef(e.range.start.surah, a),
                    ),
                  ),
              ],
            )
          else
            Row(
              children: [
                IconButton.filledTonal(
                  key: const Key('dl-start-less'),
                  tooltip: '−',
                  onPressed: _start == e.range.start
                      ? null
                      : () => setState(() {
                          _start = _step(data, -1);
                          _field.clear();
                        }),
                  icon: const Icon(Icons.remove_rounded),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: e.range.isOneSurah
                      ? TextField(
                          key: const Key('dl-start-field'),
                          controller: _field,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          onChanged: (t) => _typed(data, t),
                          decoration: InputDecoration(
                            hintText: l10n.quranDlPickAyah(
                              context.qn(_start.ayah),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.card,
                              ),
                            ),
                          ),
                        )
                      : Text(
                          context.refLabel(_start),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: tokens.textPrimary,
                          ),
                        ),
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton.filledTonal(
                  key: const Key('dl-start-more'),
                  tooltip: '+',
                  onPressed: _start == e.range.end
                      ? null
                      : () => setState(() {
                          _start = _step(data, 1);
                          _field.clear();
                        }),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.quranDlStartFrom(context.qn(_start.ayah)),
            key: const Key('dl-start-line'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        FilledButton.icon(
          key: const Key('dl-saved-play'),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.quranAccent,
            foregroundColor: tokens.quranOnAccent,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
          onPressed: () => widget.onPlay(_start),
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(l10n.quranDlPlayOffline),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          key: const Key('dl-saved-delete'),
          style: OutlinedButton.styleFrom(
            foregroundColor: tokens.readableOn(
              tokens.dangerColor,
              tokens.pageBackground,
            ),
            side: BorderSide(color: tokens.dangerColor),
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
          onPressed: widget.onDelete,
          icon: const Icon(Icons.delete_outline_rounded),
          label: Text(l10n.quranDlDelete),
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: tokens.quranInk),
        const SizedBox(width: AppSpacing.xs),
        Text(
          text,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Scene 18

/// Files of the session playing now (they may be read while deleting).
Set<QuranAudioFileKey> _playingKeys(QuranAudioHost host) {
  final c = host.current;
  final s = c?.value;
  final plan = s?.plan;
  if (s == null || plan == null || !quranAudioActive(s)) return const {};
  return {for (final clip in plan.clips) quranAudioKeyOf(plan, clip)};
}

/// "ডাউনলোড মুছবেন?": what goes, what stays for another saved range, and
/// the room it frees. The session playing from these files is stopped
/// first; downloads under way keep their files.
Future<void> confirmQuranAudioDelete(
  BuildContext context,
  WidgetRef ref, {
  required QuranAudioSavedEntry entry,
  required QuranAudioSavedState state,
}) async {
  final lib = state.library;
  final data = ref.read(quranDataProvider).value;
  if (lib == null || data == null) return;
  final host = ref.read(quranAudioHostProvider);
  // Files another owner needs: a download under way, or a downloaded
  // playlist (Playlist Phase 04), which is protected here too.
  Future<Set<QuranAudioFileKey>> needed() async => {
    for (final j in lib.downloads.jobs)
      if (j.status != QuranAudioJobStatus.done) ...j.keys,
    ...await quranPlaylistOwnedFiles(
      ref.read(quranPlaylistDownloadStoreProvider),
      () => ref.read(quranPlaylistDownloadsProvider.future),
    ),
  };
  final plan = quranAudioDeletePlan(
    entry,
    state.entries,
    state.files,
    alsoNeeded: await needed(),
  );
  if (!context.mounted) return;
  final playing = _playingKeys(host).intersection(plan.remove).isNotEmpty;
  final ok = await showQuranAudioSheet<bool>(
    context,
    (c) => _DeleteSheet(
      title: quranAudioRangeTitle(c, data, entry.range, entry.kind),
      plan: plan,
      playing: playing,
    ),
  );
  if (ok != true || !context.mounted) return;
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    if (playing) await host.current?.stop();
    // The owners are read again right before deleting: something may
    // have started to need these files while the sheet was open.
    final fresh = quranAudioDeletePlan(
      entry,
      state.entries,
      state.files,
      alsoNeeded: await needed(),
    );
    await quranAudioDelete(
      fresh,
      storage: lib.storage,
      downloads: lib.downloads,
      store: ref.read(quranAudioSavedStoreProvider),
    );
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.quranDlDeleted)));
  } on Object {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.quranDlDeleteFailed)));
  } finally {
    ref
      ..invalidate(quranAudioSavedProvider)
      ..invalidate(quranAudioDownloadedProvider);
  }
}

class _DeleteSheet extends StatelessWidget {
  const _DeleteSheet({
    required this.title,
    required this.plan,
    required this.playing,
  });

  final String title;
  final QuranAudioDeletePlan plan;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final remove = plan.remove.length, keep = plan.keep.length;
    final line = remove == 0
        ? l10n.quranDlDeleteNothing
        : keep > 0
        ? l10n.quranDlDeleteKeep(context.qn(keep), context.qn(remove))
        : l10n.quranDlDeleteFiles(context.qn(remove));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuranAudioSheetHead(
          icon: Icons.delete_outline_rounded,
          title: l10n.quranDlDeleteTitle,
          subtitle: title,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          line,
          key: const Key('dl-delete-line'),
          style: theme.textTheme.bodyLarge?.copyWith(color: tokens.textPrimary),
        ),
        if (remove > 0) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.quranDlFrees(quranAudioSize(context, plan.bytes)),
            key: const Key('dl-delete-frees'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
        ],
        if (playing) ...[
          const SizedBox(height: AppSpacing.md),
          _Banner(
            key: const Key('dl-delete-playing'),
            icon: Icons.graphic_eq_rounded,
            text: l10n.quranDlDeletePlaying,
            warn: true,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('dl-delete-no'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.textPrimary,
                  side: BorderSide(color: tokens.borderColor),
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.quranDlCancel),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: FilledButton(
                key: const Key('dl-delete-yes'),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.dangerColor,
                  foregroundColor: tokens.readableOn(
                    tokens.textInverse,
                    tokens.dangerColor,
                  ),
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.quranDlDeleteYes),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Scene 17

/// What recitation takes on the phone: downloads, the temporary cache and
/// both together, clearing the cache (downloads stay), and the download
/// settings.
class QuranAudioStoragePage extends ConsumerStatefulWidget {
  const QuranAudioStoragePage({this.fromDownloads = false, super.key});

  final bool fromDownloads;

  @override
  ConsumerState<QuranAudioStoragePage> createState() =>
      _QuranAudioStoragePageState();
}

class _QuranAudioStoragePageState extends ConsumerState<QuranAudioStoragePage> {
  bool _clearing = false;

  Future<void> _clearCache(QuranAudioLibrary lib) async {
    if (_clearing) return;
    setState(() => _clearing = true);
    final l10n = AppLocalizations.of(context);
    try {
      await lib.storage.clearCache();
      if (mounted) _say(context, l10n.quranStorageCleared);
    } on Object {
      if (mounted) _say(context, l10n.quranDlDeleteFailed);
    } finally {
      ref.invalidate(quranAudioSavedProvider);
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final savedAsync = ref.watch(quranAudioSavedProvider);
    final s = savedAsync.value;
    return _Page(
      title: l10n.quranStorageTitle,
      children: [
        Expanded(
          child: s == null
              ? const Center(child: CircularProgressIndicator())
              : s.library == null
              ? _Empty(text: l10n.quranDlNoStorage)
              : ListView(
                  padding: EdgeInsets.fromLTRB(
                    tokens.pagePadding,
                    0,
                    tokens.pagePadding,
                    AppSpacing.xl,
                  ),
                  children: [
                    _StorageChart(
                      downloads: s.downloadBytes,
                      cache: s.cacheBytes,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _Legend(
                      key: const Key('storage-downloads'),
                      color: tokens.quranAccent,
                      title: l10n.quranStorageDownloads,
                      help: l10n.quranStorageDownloadsHelp,
                      size: quranAudioSize(context, s.downloadBytes),
                    ),
                    _Legend(
                      key: const Key('storage-cache'),
                      color: tokens.secondaryAccent,
                      title: l10n.quranStorageCache,
                      help: l10n.quranStorageCacheHelp,
                      size: s.cacheBytes == null
                          ? l10n.quranStorageUnknown
                          : quranAudioSize(context, s.cacheBytes!),
                    ),
                    if (s.downloadBytes == 0 && (s.cacheBytes ?? 0) == 0)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Text(
                          l10n.quranStorageEmpty,
                          key: const Key('storage-empty'),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.quranStorageFree,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _Card(
                      key: const Key('storage-clear-cache'),
                      onTap: _clearing || (s.cacheBytes ?? 1) == 0
                          ? null
                          : () => _clearCache(s.library!),
                      child: _ActionRow(
                        icon: Icons.cleaning_services_outlined,
                        title: l10n.quranStorageClearCache,
                        subtitle: l10n.quranStorageClearCacheHint,
                        busy: _clearing,
                      ),
                    ),
                    _Card(
                      key: const Key('storage-manage'),
                      onTap: () {
                        if (widget.fromDownloads) {
                          Navigator.of(context).pop(true);
                        } else {
                          unawaited(
                            openQuranAudioDownloads(context, saved: true),
                          );
                        }
                      },
                      child: _ActionRow(
                        icon: Icons.download_done_rounded,
                        title: l10n.quranStorageManage,
                        subtitle: quranAudioSize(context, s.downloadBytes),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _Settings(downloads: s.library!.downloads),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.busy = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, color: tokens.quranInk),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (busy)
          const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          )
        else
          Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.title,
    required this.help,
    required this.size,
    super.key,
  });

  final Color color;
  final String title;
  final String help;
  final String size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.only(top: 5),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  help,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            size,
            style: theme.textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// The donut: downloads and the cache out of what recitation takes.
class _StorageChart extends StatelessWidget {
  const _StorageChart({required this.downloads, required this.cache});

  final int downloads;
  final int? cache;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final total = downloads + (cache ?? 0);
    final size = math.min(200.0, MediaQuery.sizeOf(context).width * 0.5);
    return Center(
      child: Semantics(
        label:
            '${l10n.quranStorageTotal} ${quranAudioSize(context, total)}, '
            '${l10n.quranStorageDownloads} ${quranAudioSize(context, downloads)}',
        child: SizedBox.square(
          key: const Key('storage-chart'),
          dimension: size,
          child: CustomPaint(
            painter: _DonutPainter(
              parts: [downloads.toDouble(), (cache ?? 0).toDouble()],
              colors: [tokens.quranAccent, tokens.secondaryAccent],
              track: tokens.progressTrack,
            ),
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(size * 0.2),
                child: FittedBox(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.quranStorageTotal,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                      Text(
                        quranAudioSize(context, total),
                        key: const Key('storage-total'),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.parts,
    required this.colors,
    required this.track,
  });

  final List<double> parts;
  final List<Color> colors;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.12;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    final total = parts.fold<double>(0, (s, p) => s + p);
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (var i = 0; i < parts.length; i++) {
      final sweep = parts[i] / total * math.pi * 2;
      if (sweep <= 0) continue;
      canvas.drawArc(rect, start, sweep, false, paint..color = colors[i]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.parts.join() != parts.join() ||
      old.colors.join() != colors.join() ||
      old.track != track;
}

class _Settings extends StatelessWidget {
  const _Settings({required this.downloads});

  final QuranAudioDownloadManager downloads;

  static const _limits = [50, 100, 250, 500];

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: downloads,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            key: const Key('storage-wifi-only'),
            contentPadding: EdgeInsets.zero,
            activeThumbColor: tokens.quranAccent,
            title: Text(
              l10n.quranStorageWifiOnly,
              style: theme.textTheme.titleMedium?.copyWith(
                color: tokens.textPrimary,
              ),
            ),
            value: downloads.wifiOnly,
            onChanged: (v) => unawaited(downloads.setWifiOnly(v)),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.quranStorageCacheLimit,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          QuranAudioChoiceGrid(
            perRow: 4,
            children: [
              for (final mb in _limits)
                QuranAudioOption(
                  key: Key('storage-limit-$mb'),
                  label: quranAudioSize(context, mb * 1000000),
                  selected: downloads.cacheLimitMb == mb,
                  onTap: () => unawaited(downloads.setCacheLimitMb(mb)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
