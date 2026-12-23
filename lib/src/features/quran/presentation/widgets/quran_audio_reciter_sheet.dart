import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_audio_library.dart';
import '../../data/quran_audio_prefs.dart';
import '../../data/quran_audio_sample.dart';
import '../../data/quran_audio_service.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_audio.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';

/// "কারি ও অডিওর মান" (audio UI Scene 04): the reciters with a short
/// sample each, the qualities their files really come in, and how much of
/// [surah] [from]..[to] is downloaded for the choice. "নিশ্চিত করুন" saves
/// the choice for next time and gives it back; nothing starts playing.
/// Null when closed without confirming.
Future<QuranAudioChoice?> showQuranAudioReciterSheet(
  BuildContext context, {
  required QuranAudioChoice choice,
  required int surah,
  required int from,
  required int to,
  bool remember = true,
}) {
  return showAppBottomSheet<QuranAudioChoice>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: context.tokens.pageBackground,
    builder: (_) => QuranAudioReciterSheet(
      choice: choice,
      surah: surah,
      from: from,
      to: to,
      remember: remember,
    ),
  );
}

class QuranAudioReciterSheet extends ConsumerStatefulWidget {
  const QuranAudioReciterSheet({
    required this.choice,
    required this.surah,
    required this.from,
    required this.to,
    this.remember = true,
    super.key,
  });

  final QuranAudioChoice choice;
  final int surah;
  final int from;
  final int to;

  /// Saves the choice as the listener's usual one; false for a choice of
  /// its own (a playlist's reciter).
  final bool remember;

  @override
  ConsumerState<QuranAudioReciterSheet> createState() =>
      _QuranAudioReciterSheetState();
}

class _QuranAudioReciterSheetState
    extends ConsumerState<QuranAudioReciterSheet> {
  late QuranAudioChoice _choice = widget.choice.checked;
  QuranReciterSample? _sample;

  @override
  void dispose() {
    _sample?.dispose();
    super.dispose();
  }

  QuranReciterSample? _sampleFor() {
    final existing = _sample;
    if (existing != null) return existing;
    final data = ref.read(quranDataProvider).value;
    if (data == null) return null;
    final s = QuranReciterSample(
      engine: ref.read(quranAudioSampleEngineProvider),
      data: data,
      listening: ref.read(quranAudioHostProvider).current,
      local: (plan) async {
        final lib = await ref.read(quranAudioLibraryProvider.future);
        return (await lib.resolve(plan)).plan;
      },
    );
    s.addListener(_onSample);
    return _sample = s;
  }

  void _onSample() {
    if (!mounted) return;
    setState(() {});
    final failed = _sample?.failedId;
    if (failed != null && _sample?.playingId == null) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).quranAudioSampleFailed),
          ),
        );
    }
  }

  void _pickReciter(QuranReciter r) => setState(() {
    _choice = QuranAudioChoice(
      reciterId: r.id,
      quality: _choice.quality,
    ).checked;
  });

  Future<void> _confirm() async {
    await _sample?.stop();
    if (widget.remember) {
      unawaited(ref.read(quranAudioChoiceStoreProvider).save(_choice));
    }
    if (mounted) Navigator.of(context).pop(_choice);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final downloaded =
        ref.watch(quranAudioDownloadedProvider).value ??
        const QuranAudioDownloaded();
    final count = widget.to - widget.from + 1;
    final have = downloaded.countIn(
      _choice,
      widget.surah,
      widget.from,
      widget.to,
    );
    final qualities = quranAudioQualitiesFor(_choice.reciterId);
    final sample = _sample;
    final surahCount = ref
        .watch(quranDataProvider)
        .value
        ?.surah(widget.surah)
        .ayahCount;
    final whole = widget.from == 1 && widget.to == surahCount;
    final rangeText = whole
        ? l10n.quranAyahCount(context.qn(count))
        : count == 1
        ? l10n.quranAyahNumberLabel(context.qn(widget.from))
        : l10n.quranFindRangeShortMany(
            context.qn(widget.from),
            context.qn(widget.to),
          );
    final section = theme.textTheme.titleMedium?.copyWith(
      color: tokens.textPrimary,
      fontWeight: FontWeight.w700,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.92),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          tokens.pagePadding,
          AppSpacing.md,
          tokens.pagePadding,
          AppSpacing.lg + media.padding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
                        l10n.quranAudioReciterTitle,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${context.surahName(widget.surah)} · $rangeText',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: tokens.textPrimary),
                ),
              ],
            ),
            Divider(height: AppSpacing.xl, color: tokens.dividerColor),
            Text(l10n.quranAudioPickReciter, style: section),
            const SizedBox(height: AppSpacing.sm),
            for (final r in quranAudioReciters) ...[
              _ReciterTile(
                key: Key('audio-reciter-${r.id}'),
                reciter: r,
                selected: _choice.reciterId == r.id,
                playing: sample?.playingId == r.id,
                loading: sample?.playingId == r.id && sample!.loading,
                onTap: () => _pickReciter(r),
                onSample: () =>
                    unawaited(_sampleFor()?.toggle(r.id, _choice.quality)),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Divider(height: AppSpacing.xl, color: tokens.dividerColor),
            Text(l10n.quranAudioQuality, style: section),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (final (i, q) in qualities.indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _QualityTile(
                      key: Key('audio-quality-${q.kbps}'),
                      quality: q,
                      selected: _choice.quality == q,
                      onTap: () => setState(
                        () => _choice = QuranAudioChoice(
                          reciterId: _choice.reciterId,
                          quality: q,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            QuranAudioOfflineBanner(have: have, count: count),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              key: const Key('audio-reciter-confirm'),
              onPressed: _confirm,
              style: FilledButton.styleFrom(
                backgroundColor: tokens.quranAccent,
                foregroundColor: tokens.quranOnAccent,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                l10n.quranAudioConfirm,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.quranOnAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReciterTile extends StatelessWidget {
  const _ReciterTile({
    required this.reciter,
    required this.selected,
    required this.playing,
    required this.loading,
    required this.onTap,
    required this.onSample,
    super.key,
  });

  final QuranReciter reciter;
  final bool selected;
  final bool playing;
  final bool loading;
  final VoidCallback onTap;
  final VoidCallback onSample;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final bangla = context.isBangla;
    final name = bangla ? reciter.nameBn : reciter.nameEn;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? tokens.quranSoft : tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected
                ? tokens.quranAccent.withValues(alpha: 0.55)
                : tokens.borderColor,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? tokens.quranInk : tokens.textMuted,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (bangla)
                        Text(
                          reciter.nameEn,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: tokens.borderColor,
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                ),
                Tooltip(
                  message: playing
                      ? l10n.quranAudioSampleStop
                      : l10n.quranAudioSampleOf(name),
                  child: InkWell(
                    key: Key('audio-sample-${reciter.id}'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: onSample,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 60,
                        minHeight: 56,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox.square(
                            dimension: 34,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: tokens.quranInk,
                                  width: 1.4,
                                ),
                              ),
                              child: loading
                                  ? Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: tokens.quranInk,
                                      ),
                                    )
                                  : Icon(
                                      playing
                                          ? Icons.stop_rounded
                                          : Icons.play_arrow_rounded,
                                      size: 20,
                                      color: tokens.quranInk,
                                    ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.quranAudioSample,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QualityTile extends StatelessWidget {
  const _QualityTile({
    required this.quality,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final QuranAudioQuality quality;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final hint = quality == QuranAudioQuality.kbps64
        ? l10n.quranAudioQualityLow
        : l10n.quranAudioQualityHigh;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? tokens.quranSoft : tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected
                ? tokens.quranAccent.withValues(alpha: 0.55)
                : tokens.borderColor,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  Icon(Icons.check_rounded, color: tokens.quranInk),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Flexible(
                  child: Column(
                    children: [
                      Text(
                        l10n.quranAudioKbps(context.qn(quality.kbps)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 🟢 all offline / 🟡 some / ☁️ needs the internet, for the chosen
/// reciter and quality.
class QuranAudioOfflineBanner extends StatelessWidget {
  const QuranAudioOfflineBanner({
    required this.have,
    required this.count,
    super.key,
  });

  final int have;
  final int count;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final (Color tone, IconData icon, String text) = have >= count
        ? (
            tokens.successColor,
            Icons.download_done_rounded,
            l10n.quranAudioOfflineAll(context.qn(count)),
          )
        : have > 0
        ? (
            tokens.warningColor,
            Icons.downloading_rounded,
            l10n.quranAudioOfflineSome(context.qn(have), context.qn(count)),
          )
        : (tokens.infoColor, Icons.cloud_outlined, l10n.quranAudioOfflineNone);
    final surface = Color.lerp(tokens.cardBackground, tone, 0.12)!;
    return Container(
      key: const Key('audio-offline-status'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: tokens.readableOn(tone, surface)),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
