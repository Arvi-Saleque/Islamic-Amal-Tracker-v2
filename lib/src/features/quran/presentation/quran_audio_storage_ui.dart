import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../data/quran_audio_downloads.dart';
import '../data/quran_audio_library.dart';
import '../data/quran_audio_storage.dart';
import '../data/quran_repository.dart';
import '../domain/quran_audio.dart';
import '../domain/quran_audio_files.dart';
import '../domain/quran_models.dart';
import 'quran_l10n.dart';

/// Phase 2 (docs/notes/quran-audio-phase2.md): basic download controls
/// for the audio test page and the recitation storage page. Not the final
/// audio UI; words stay here in both languages until then.

String _t(BuildContext context, String bn, String en) =>
    context.isBangla ? bn : en;

String quranAudioBytes(BuildContext context, int bytes) {
  final mb = bytes / 1000000;
  final text = mb >= 1000
      ? '${(mb / 1000).toStringAsFixed(2)} GB'
      : mb >= 10
      ? '${mb.toStringAsFixed(0)} MB'
      : '${mb.toStringAsFixed(1)} MB';
  return context.isBangla ? context.qn(text) : text;
}

String _reciterName(BuildContext context, String id) {
  final r = quranReciterById(id);
  if (r == null) return id;
  return context.isBangla ? r.nameBn : r.nameEn;
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String yes,
  bool danger = false,
}) async {
  final tokens = context.tokens;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: Text(_t(context, 'না', 'Cancel')),
        ),
        TextButton(
          key: const Key('audio-confirm-yes'),
          onPressed: () => Navigator.pop(c, true),
          child: Text(
            yes,
            style: danger ? TextStyle(color: tokens.dangerColor) : null,
          ),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Download buttons, queue and settings for the test page's range.
class QuranAudioDownloadPanel extends ConsumerStatefulWidget {
  const QuranAudioDownloadPanel({
    super.key,
    required this.data,
    required this.reciterId,
    required this.quality,
    required this.plan,
  });

  final QuranData data;
  final String reciterId;
  final QuranAudioQuality quality;

  /// The range picked on the page (may be invalid).
  final QuranAudioPlan plan;

  @override
  ConsumerState<QuranAudioDownloadPanel> createState() =>
      _QuranAudioDownloadPanelState();
}

class _QuranAudioDownloadPanelState
    extends ConsumerState<QuranAudioDownloadPanel> {
  String? _message;
  bool _busy = false;

  Future<void> _download(
    QuranAudioLibrary lib,
    QuranAudioDownloadKind kind,
    QuranRef start,
    QuranRef end,
  ) async {
    final m = lib.downloads;
    setState(() => _busy = true);
    try {
      final p = await m.preview(
        reciterId: widget.reciterId,
        quality: widget.quality,
        start: start,
        end: end,
      );
      if (!mounted) return;
      if (p.total > 0 && p.onPhone < p.total) {
        if (m.needsMobileDataQuestion(p.estimate)) {
          final ok = await _confirm(
            context,
            title: _t(context, 'মোবাইল ডেটায় নামাবেন?', 'Use mobile data?'),
            body: _t(
              context,
              'প্রায় ${quranAudioBytes(context, p.estimate)} নামবে। Wi-Fi নেই, মোবাইল ডেটা খরচ হবে।',
              'About ${quranAudioBytes(context, p.estimate)} will be downloaded over mobile data.',
            ),
            yes: _t(context, 'নামান', 'Download'),
          );
          if (!ok || !mounted) return;
        }
      }
      final r = await m.add(
        kind: kind,
        reciterId: widget.reciterId,
        quality: widget.quality,
        start: start,
        end: end,
      );
      if (!mounted) return;
      final q = context.qn;
      setState(() {
        _message = r.newFiles == 0 && r.alreadyQueued == 0
            ? _t(
                context,
                'সব ${q(r.total)}টা ফাইল আগেই ফোনে আছে।',
                'All ${r.total} files are already on the phone.',
              )
            : _t(
                context,
                '${q(r.total)}টা ফাইলের মধ্যে ${q(r.alreadyOnPhone)}টা আগেই আছে, '
                    '${q(r.alreadyQueued)}টা আগেই সারিতে, নতুন নামবে ${q(r.newFiles)}টা।',
                '${r.total} files: ${r.alreadyOnPhone} already here, '
                    '${r.alreadyQueued} already queued, ${r.newFiles} new.',
              );
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final libAsync = ref.watch(quranAudioLibraryProvider);
    final tokens = context.tokens;
    return libAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (e, _) => Text('$e', style: TextStyle(color: tokens.dangerColor)),
      data: (lib) => ListenableBuilder(
        listenable: lib.downloads,
        builder: (context, _) => _panel(context, lib),
      ),
    );
  }

  Widget _panel(BuildContext context, QuranAudioLibrary lib) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final m = lib.downloads;
    final range = widget.plan.range;
    final surah = range?.start.surah;
    final enabled = !_busy;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Padding(
        padding: EdgeInsets.all(tokens.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _t(context, 'অফলাইনের জন্য নামান', 'Download for offline'),
              style: theme.textTheme.titleSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                OutlinedButton(
                  key: const Key('audio-dl-ayah'),
                  onPressed: enabled && range != null
                      ? () => _download(
                          lib,
                          QuranAudioDownloadKind.ayah,
                          range.start,
                          range.start,
                        )
                      : null,
                  child: Text(_t(context, 'প্রথম আয়াত', 'First ayah')),
                ),
                OutlinedButton(
                  key: const Key('audio-dl-range'),
                  onPressed: enabled && range != null
                      ? () => _download(
                          lib,
                          QuranAudioDownloadKind.range,
                          range.start,
                          range.end,
                        )
                      : null,
                  child: Text(_t(context, 'এই রেঞ্জ', 'This range')),
                ),
                OutlinedButton(
                  key: const Key('audio-dl-surah'),
                  onPressed: enabled && surah != null
                      ? () {
                          final r = quranSurahRange(widget.data, surah);
                          _download(
                            lib,
                            QuranAudioDownloadKind.surah,
                            r.start,
                            r.end,
                          );
                        }
                      : null,
                  child: Text(_t(context, 'পুরো সূরা', 'Whole surah')),
                ),
                OutlinedButton(
                  key: const Key('audio-dl-quran'),
                  onPressed: enabled
                      ? () async {
                          final r = quranWholeRange(widget.data);
                          final est = quranAudioEstimateBytes(
                            6236,
                            widget.quality,
                          );
                          final ok = await _confirm(
                            context,
                            title: _t(
                              context,
                              'পুরো কুরআন নামাবেন?',
                              'Download the whole Quran?',
                            ),
                            body: _t(
                              context,
                              'প্রায় ${quranAudioBytes(context, est)} জায়গা লাগবে।',
                              'This needs about ${quranAudioBytes(context, est)}.',
                            ),
                            yes: _t(context, 'নামান', 'Download'),
                          );
                          if (ok) {
                            await _download(
                              lib,
                              QuranAudioDownloadKind.quran,
                              r.start,
                              r.end,
                            );
                          }
                        }
                      : null,
                  child: Text(_t(context, 'পুরো কুরআন', 'Whole Quran')),
                ),
              ],
            ),
            if (_message case final msg?) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                msg,
                key: const Key('audio-dl-message'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ],
            SwitchListTile(
              key: const Key('audio-wifi-only'),
              contentPadding: EdgeInsets.zero,
              title: Text(_t(context, 'শুধু Wi-Fi-তে নামান', 'Wi-Fi only')),
              value: m.wifiOnly,
              onChanged: (v) => m.setWifiOnly(v),
            ),
            if (_waitText(context, m.wait) case final w?)
              Text(
                w,
                key: const Key('audio-dl-wait'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.warningColor,
                ),
              ),
            for (final job in m.jobs) _JobTile(job: job, manager: m),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                if (m.jobs.any((j) => j.status == QuranAudioJobStatus.done))
                  TextButton(
                    onPressed: m.clearFinished,
                    child: Text(_t(context, 'শেষগুলো সরান', 'Clear finished')),
                  ),
                TextButton.icon(
                  key: const Key('audio-open-storage'),
                  onPressed: () => openQuranAudioStorage(context),
                  icon: const Icon(Icons.sd_storage_outlined),
                  label: Text(_t(context, 'স্টোরেজ', 'Storage')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String? _waitText(BuildContext context, QuranAudioWait w) => switch (w) {
  QuranAudioWait.none => null,
  QuranAudioWait.offline => _t(
    context,
    'নেট নেই। নেট এলে নিজে থেকে চলবে।',
    'Offline. Downloads go on when the network is back.',
  ),
  QuranAudioWait.waitingWifi => _t(
    context,
    'Wi-Fi-র অপেক্ষায় (শুধু Wi-Fi চালু)।',
    'Waiting for Wi-Fi (Wi-Fi only is on).',
  ),
  QuranAudioWait.storageFull => _t(
    context,
    'ফোনে জায়গা নেই। জায়গা খালি করে "চালু" চাপুন।',
    'Phone storage is full. Free some space and tap Resume.',
  ),
};

class _JobTile extends StatelessWidget {
  const _JobTile({required this.job, required this.manager});

  final QuranAudioJob job;
  final QuranAudioDownloadManager manager;

  String _title(BuildContext context) {
    final q = context.qn;
    final who = _reciterName(context, job.reciterId);
    final range = switch (job.kind) {
      QuranAudioDownloadKind.quran => _t(context, 'পুরো কুরআন', 'Whole Quran'),
      QuranAudioDownloadKind.surah =>
        '${context.surahName(job.start.surah)} (${_t(context, 'পুরো', 'whole')})',
      _ when job.start == job.end =>
        '${context.surahName(job.start.surah)} ${q(job.start.ayah)}',
      _ when job.start.surah == job.end.surah =>
        '${context.surahName(job.start.surah)} ${q(job.start.ayah)}–${q(job.end.ayah)}',
      _ =>
        '${q(job.start.surah)}:${q(job.start.ayah)} – ${q(job.end.surah)}:${q(job.end.ayah)}',
    };
    return '$range · $who · ${q(job.quality.kbps)}k';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final q = context.qn;
    final status = job.status;
    final statusText = switch (status) {
      QuranAudioJobStatus.done => _t(context, 'শেষ', 'Done'),
      QuranAudioJobStatus.paused => _t(context, 'থামানো', 'Paused'),
      QuranAudioJobStatus.failed => _t(
        context,
        '${q(job.failedFiles)}টা আসেনি',
        '${job.failedFiles} failed',
      ),
      QuranAudioJobStatus.active => _t(context, 'চলছে', 'Downloading'),
    };
    return Padding(
      key: Key('audio-job-${job.id}'),
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _title(context),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: job.totalFiles == 0 ? 0 : job.doneFiles / job.totalFiles,
            color: tokens.progressFill,
            backgroundColor: tokens.progressTrack,
          ),
          const SizedBox(height: 4),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Text(
                '${q(job.doneFiles)}/${q(job.totalFiles)} · $statusText'
                '${job.bytes > 0 ? ' · ${quranAudioBytes(context, job.bytes)}' : ''}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: status == QuranAudioJobStatus.failed
                      ? tokens.dangerColor
                      : tokens.textSecondary,
                ),
              ),
              if (status == QuranAudioJobStatus.active)
                TextButton(
                  key: const Key('audio-job-pause'),
                  onPressed: () => manager.pause(job.id),
                  child: Text(_t(context, 'থামান', 'Pause')),
                ),
              if (status == QuranAudioJobStatus.paused)
                TextButton(
                  key: const Key('audio-job-resume'),
                  onPressed: () => manager.resume(job.id),
                  child: Text(_t(context, 'চালু', 'Resume')),
                ),
              if (status == QuranAudioJobStatus.failed)
                TextButton(
                  key: const Key('audio-job-retry'),
                  onPressed: () => manager.retry(job.id),
                  child: Text(_t(context, 'আবার চেষ্টা', 'Retry')),
                ),
              if (status != QuranAudioJobStatus.done)
                TextButton(
                  key: const Key('audio-job-cancel'),
                  onPressed: () => manager.cancel(job.id),
                  child: Text(_t(context, 'বাতিল', 'Cancel')),
                ),
            ],
          ),
          if (job.lastError case final e?
              when status != QuranAudioJobStatus.done)
            Text(
              e,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> openQuranAudioStorage(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => const QuranAudioStorageScreen()),
    );

/// What recitation files take on the phone, and removing them.
class QuranAudioStorageScreen extends ConsumerStatefulWidget {
  const QuranAudioStorageScreen({super.key});

  @override
  ConsumerState<QuranAudioStorageScreen> createState() =>
      _QuranAudioStorageScreenState();
}

class _QuranAudioStorageScreenState
    extends ConsumerState<QuranAudioStorageScreen> {
  QuranAudioUsage? _usage;
  int? _cache;

  Future<void> _load(QuranAudioLibrary lib) async {
    final usage = await lib.storage.downloadsUsage();
    final cache = await lib.storage.cacheBytes();
    if (!mounted) return;
    setState(() {
      _usage = usage;
      _cache = cache;
    });
  }

  Future<void> _delete(
    QuranAudioLibrary lib,
    bool Function(QuranAudioFileKey) matches,
    Future<void> Function() delete,
  ) async {
    await lib.downloads.beforeDelete(matches);
    await delete();
    await lib.downloads.afterDelete();
    await _load(lib);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final libAsync = ref.watch(quranAudioLibraryProvider);
    final dataAsync = ref.watch(quranDataProvider);
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(_t(context, 'তিলাওয়াতের স্টোরেজ', 'Recitation storage')),
      ),
      body: switch ((libAsync, dataAsync)) {
        (AsyncData(value: final lib), AsyncData(value: final data)) => () {
          if (_usage == null) unawaited(_load(lib));
          return _body(context, lib, data);
        }(),
        (AsyncError(:final error), _) ||
        (_, AsyncError(:final error)) => Center(child: Text('$error')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _body(BuildContext context, QuranAudioLibrary lib, QuranData data) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final q = context.qn;
    final usage = _usage;
    if (usage == null) return const Center(child: CircularProgressIndicator());
    final m = lib.downloads;
    final limits = const [50, 100, 250, 500];
    final title = theme.textTheme.titleSmall?.copyWith(
      color: tokens.textPrimary,
      fontWeight: FontWeight.w600,
    );
    final small = theme.textTheme.bodySmall?.copyWith(
      color: tokens.textSecondary,
    );
    return ListView(
      padding: EdgeInsets.all(tokens.pagePadding),
      children: [
        Text(
          _t(
            context,
            'নামানো ফাইল: ${quranAudioBytes(context, usage.bytes)}',
            'Downloads: ${quranAudioBytes(context, usage.bytes)}',
          ),
          key: const Key('audio-storage-total'),
          style: title,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _t(
            context,
            'সাময়িক cache: ${quranAudioBytes(context, _cache ?? 0)} '
                '(সীমা ${q(m.cacheLimitMb)} MB; শোনার সময় জমে, পুরনোগুলো নিজে মুছে যায়)',
            'Temporary cache: ${quranAudioBytes(context, _cache ?? 0)} '
                '(limit ${m.cacheLimitMb} MB; filled while listening, oldest removed)',
          ),
          style: small,
        ),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final l in limits)
              ChoiceChip(
                label: Text('${q(l)} MB'),
                selected: m.cacheLimitMb == l,
                onSelected: (_) async {
                  await m.setCacheLimitMb(l);
                  await _load(lib);
                },
              ),
          ],
        ),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            TextButton(
              key: const Key('audio-clear-cache'),
              onPressed: () async {
                await lib.storage.clearCache();
                await _load(lib);
              },
              child: Text(_t(context, 'cache মুছুন', 'Clear cache')),
            ),
            if (usage.sets.isNotEmpty)
              TextButton(
                key: const Key('audio-delete-all'),
                onPressed: () async {
                  final ok = await _confirm(
                    context,
                    title: _t(context, 'সব মুছবেন?', 'Delete everything?'),
                    body: _t(
                      context,
                      'সব কারির নামানো ফাইল (${quranAudioBytes(context, usage.bytes)}) মুছে যাবে।',
                      'All downloaded recitation (${quranAudioBytes(context, usage.bytes)}) will be removed.',
                    ),
                    yes: _t(context, 'সব মুছুন', 'Delete all'),
                    danger: true,
                  );
                  if (ok) {
                    await _delete(
                      lib,
                      (_) => true,
                      lib.storage.deleteAllDownloads,
                    );
                  }
                },
                child: Text(
                  _t(context, 'সব মুছুন', 'Delete all'),
                  style: TextStyle(color: tokens.dangerColor),
                ),
              ),
          ],
        ),
        if (usage.sets.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.lg),
            child: Text(
              _t(
                context,
                'কোনো তিলাওয়াত নামানো নেই।',
                'No recitation downloaded.',
              ),
              style: small,
            ),
          ),
        for (final set in usage.sets) ...[
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_reciterName(context, set.reciterId)} · ${q(set.quality.kbps)} kbps',
                  style: title,
                ),
              ),
              TextButton(
                key: Key('audio-delete-set-${set.id}'),
                onPressed: () async {
                  final ok = await _confirm(
                    context,
                    title: _t(
                      context,
                      'এই কারির ফাইল মুছবেন?',
                      'Delete this reciter?',
                    ),
                    body: _t(
                      context,
                      '${_reciterName(context, set.reciterId)} ${q(set.quality.kbps)} kbps-এর সব ফাইল (${quranAudioBytes(context, set.bytes)}) মুছে যাবে।',
                      'All ${set.quality.kbps} kbps files of this reciter (${quranAudioBytes(context, set.bytes)}) will be removed.',
                    ),
                    yes: _t(context, 'মুছুন', 'Delete'),
                    danger: true,
                  );
                  if (ok) {
                    await _delete(
                      lib,
                      (k) => k.setId == set.id,
                      () => lib.storage.deleteSet(set.id),
                    );
                  }
                },
                child: Text(
                  _t(context, 'মুছুন', 'Delete'),
                  style: TextStyle(color: tokens.dangerColor),
                ),
              ),
            ],
          ),
          Text(
            _t(
              context,
              '${quranAudioBytes(context, set.bytes)} · ${q(set.ayahCount)} আয়াত · ${q(set.surahs.length)} সূরা',
              '${quranAudioBytes(context, set.bytes)} · ${set.ayahCount} ayahs · ${set.surahs.length} surahs',
            ),
            style: small,
          ),
          for (final e
              in (set.surahs.entries.toList()
                ..sort((a, b) => a.key.compareTo(b.key))))
            _SurahRow(
              surah: e.key,
              usage: e.value,
              ayahCount: data.surah(e.key).ayahCount,
              onDelete: () async {
                final ok = await _confirm(
                  context,
                  title: _t(context, 'এই সূরা মুছবেন?', 'Delete this surah?'),
                  body: _t(
                    context,
                    '${context.surahName(e.key)}-এর নামানো ফাইল মুছে যাবে।',
                    'Downloaded files of ${context.surahName(e.key)} will be removed.',
                  ),
                  yes: _t(context, 'মুছুন', 'Delete'),
                  danger: true,
                );
                if (ok) {
                  await _delete(
                    lib,
                    (k) => k.setId == set.id && k.surah == e.key,
                    () => lib.storage.deleteSurah(set.id, e.key),
                  );
                }
              },
            ),
        ],
      ],
    );
  }
}

class _SurahRow extends StatelessWidget {
  const _SurahRow({
    required this.surah,
    required this.usage,
    required this.ayahCount,
    required this.onDelete,
  });

  final int surah;
  final QuranAudioSurahUsage usage;
  final int ayahCount;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final q = context.qn;
    final complete = usage.ayahs.length >= ayahCount;
    return ListTile(
      key: Key('audio-surah-row-$surah'),
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(
        '${q(surah)}. ${context.surahName(surah)}',
        style: TextStyle(color: tokens.textPrimary),
      ),
      subtitle: Text(
        '${complete ? _t(context, 'পুরো', 'Complete') : _t(context, 'আংশিক', 'Partial')} · '
        '${q(usage.ayahs.length)}/${q(ayahCount)} · ${quranAudioBytes(context, usage.bytes)}',
        style: TextStyle(
          color: complete ? tokens.successColor : tokens.textSecondary,
        ),
      ),
      trailing: IconButton(
        tooltip: _t(context, 'মুছুন', 'Delete'),
        icon: Icon(Icons.delete_outline, color: tokens.dangerColor),
        onPressed: onDelete,
      ),
    );
  }
}
