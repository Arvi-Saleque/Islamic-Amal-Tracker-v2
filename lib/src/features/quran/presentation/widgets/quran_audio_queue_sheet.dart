import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_audio_player.dart';
import '../../data/quran_audio_prefs.dart';
import '../../domain/quran_audio.dart';
import '../quran_audio_ui_common.dart';
import '../quran_l10n.dart';
import 'quran_audio_equalizer.dart';
import 'quran_audio_reciter_sheet.dart';
import 'quran_look.dart';

/// "আয়াতের তালিকা" (audio UI Scene 11): every ayah of the range playing,
/// which were heard, which plays now (live), which are left, and a tap
/// plays one. It reads the shared player; it holds no audio itself.
Future<void> showQuranAudioQueueSheet(
  BuildContext context, {
  required QuranAudioController controller,
}) => showAppBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: context.tokens.pageBackground,
  builder: (_) => QuranAudioQueueSheet(controller: controller),
);

class QuranAudioQueueSheet extends ConsumerStatefulWidget {
  const QuranAudioQueueSheet({required this.controller, super.key});

  final QuranAudioController controller;

  /// Ranges longer than this get the ayah-number search.
  static const findFrom = 20;

  @override
  ConsumerState<QuranAudioQueueSheet> createState() =>
      _QuranAudioQueueSheetState();
}

class _QuranAudioQueueSheetState extends ConsumerState<QuranAudioQueueSheet> {
  ScrollController? _scroll;
  final _find = TextEditingController();

  /// The listener scrolled the list themselves: stop following the ayah.
  bool _userScrolled = false;
  int? _followed;
  String? _findError;

  static const _rowHeight = 64.0;

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  /// The clips that are ayahs (a bismillah has no row of its own).
  List<int> _rows(QuranAudioPlan plan) => [
    for (var i = 0; i < plan.clips.length; i++)
      if (!plan.clips[i].isBismillah) i,
  ];

  int _rowOf(List<int> rows, int clip) {
    for (var r = 0; r < rows.length; r++) {
      if (rows[r] >= clip) return r;
    }
    return rows.length - 1;
  }

  void _follow(List<int> rows, int clip, double extent) {
    final c = _scroll;
    if (c == null || !c.hasClients || _userScrolled || _followed == clip) {
      return;
    }
    _followed = clip;
    final target = ((_rowOf(rows, clip) - 2) * extent).clamp(
      0.0,
      c.position.maxScrollExtent,
    );
    unawaited(
      c.animateTo(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      ),
    );
  }

  void _findAyah(QuranAudioPlan plan, List<int> rows, double extent) {
    final l10n = AppLocalizations.of(context);
    final n = int.tryParse(AppNumberFormatter.normalizeDigits(_find.text));
    final r = rows.indexWhere((i) => plan.clips[i].ref.ayah == n);
    if (n == null || r < 0) {
      setState(
        () => _findError = n == null
            ? null
            : l10n.quranQueueNotInRange(context.qn(n)),
      );
      return;
    }
    setState(() {
      _findError = null;
      _userScrolled = true;
    });
    unawaited(
      _scroll?.animateTo(
        (r * extent).clamp(0.0, _scroll!.position.maxScrollExtent),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final extent = _rowHeight * media.textScaler.scale(1).clamp(1.0, 1.6);
    return ValueListenableBuilder<QuranAudioState>(
      valueListenable: widget.controller,
      builder: (context, state, _) {
        final plan = state.plan;
        if (plan == null || plan.range == null) {
          return const SizedBox(height: 200);
        }
        final rows = _rows(plan);
        final choice = QuranAudioChoice(
          reciterId: plan.reciterId,
          quality: plan.quality,
        );
        final downloaded =
            ref.watch(quranAudioDownloadedProvider).value ??
            const QuranAudioDownloaded();
        bool saved(int clip) {
          final r = plan.clips[clip].ref;
          return downloaded.ayahsOf(choice, r.surah).contains(r.ayah);
        }

        final have = rows.where(saved).length;
        // Mark the ayahs that need the internet only when some are saved.
        final mark = have > 0 && have < rows.length;
        _scroll ??= ScrollController(
          initialScrollOffset: ((_rowOf(rows, state.index) - 2) * extent).clamp(
            0.0,
            double.infinity,
          ),
        );
        _followed ??= state.index;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => mounted ? _follow(rows, state.index, extent) : null,
        );
        return SizedBox(
          height: media.size.height * 0.82,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(state: state, rows: rows),
              if (rows.length > QuranAudioQueueSheet.findFrom)
                _FindField(
                  controller: _find,
                  error: _findError,
                  onSubmit: () => _findAyah(plan, rows, extent),
                ),
              Expanded(
                child: NotificationListener<UserScrollNotification>(
                  onNotification: (_) {
                    _userScrolled = true;
                    return false;
                  },
                  child: ListView.builder(
                    key: const Key('audio-queue-list'),
                    controller: _scroll,
                    itemExtent: extent,
                    padding: EdgeInsets.fromLTRB(
                      context.tokens.pagePadding / 2,
                      0,
                      context.tokens.pagePadding / 2,
                      AppSpacing.xl + media.padding.bottom,
                    ),
                    itemCount: rows.length,
                    itemBuilder: (context, r) {
                      final clip = rows[r];
                      // The bismillah before ayah 1 plays as part of it.
                      final current =
                          clip == state.index ||
                          (state.index == clip - 1 &&
                              plan.clips[clip - 1].isBismillah);
                      return _Row(
                        key: Key('audio-queue-$clip'),
                        clip: plan.clips[clip],
                        status: _status(state, clip, current),
                        progress: current ? _progress(state) : null,
                        playing: current && quranAudioPlaying(state),
                        notOffline: mark && !saved(clip),
                        onTap: () => unawaited(widget.controller.jumpTo(clip)),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  _RowStatus _status(QuranAudioState s, int clip, bool current) {
    if (current) {
      return s.status == QuranAudioStatus.paused
          ? _RowStatus.paused
          : _RowStatus.playing;
    }
    if (s.heard.contains(clip)) return _RowStatus.heard;
    if (s.skipped.contains(clip)) return _RowStatus.skipped;
    return _RowStatus.left;
  }

  double? _progress(QuranAudioState s) {
    final d = s.duration;
    if (d == null || d.inMilliseconds == 0 || s.inGap) return null;
    return (s.position.inMilliseconds / d.inMilliseconds).clamp(0.0, 1.0);
  }
}

enum _RowStatus { heard, playing, paused, left, skipped }

class _Header extends ConsumerWidget {
  const _Header({required this.state, required this.rows});

  final QuranAudioState state;
  final List<int> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final plan = state.plan!;
    final range = plan.range!;
    final choice = QuranAudioChoice(
      reciterId: plan.reciterId,
      quality: plan.quality,
    );
    final downloaded =
        ref.watch(quranAudioDownloadedProvider).value ??
        const QuranAudioDownloaded();
    var have = 0;
    for (final i in rows) {
      final r = plan.clips[i].ref;
      if (downloaded.ayahsOf(choice, r.surah).contains(r.ayah)) have++;
    }
    final small = theme.textTheme.bodyMedium?.copyWith(
      color: tokens.textSecondary,
    );
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        tokens.pagePadding,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Icon(
                  Icons.format_list_bulleted_rounded,
                  size: 30,
                  color: tokens.quranInk,
                ),
              ),
              Container(
                width: 1,
                height: 36,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                color: tokens.borderColor,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.quranQueueTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      range.isOneSurah
                          ? '${context.surahName(range.start.surah)} · '
                                '${quranAyahsLabel(context, range)}'
                          : context.rangeLabel(range),
                      style: small,
                    ),
                    Text(
                      '${quranReciterName(context, plan.reciterId)} · '
                      '${l10n.quranAudioKbps(context.qn(plan.quality.kbps))}',
                      style: small,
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
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
            child: QuranAudioOfflineBanner(have: have, count: rows.length),
          ),
        ],
      ),
    );
  }
}

class _FindField extends StatelessWidget {
  const _FindField({
    required this.controller,
    required this.error,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final String? error;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: tokens.borderColor),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        0,
        tokens.pagePadding,
        AppSpacing.sm,
      ),
      child: TextField(
        key: const Key('audio-queue-find'),
        controller: controller,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.search,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp('[0-9০-৯]')),
          LengthLimitingTextInputFormatter(3),
        ],
        onSubmitted: (_) => onSubmit(),
        decoration: InputDecoration(
          hintText: l10n.quranQueueFind,
          errorText: error,
          prefixIcon: Icon(Icons.search_rounded, color: tokens.textSecondary),
          filled: true,
          fillColor: tokens.cardBackground,
          isDense: true,
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: tokens.quranAccent, width: 1.4),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.clip,
    required this.status,
    required this.progress,
    required this.playing,
    required this.notOffline,
    required this.onTap,
    super.key,
  });

  final bool notOffline;
  final QuranAudioClip clip;
  final _RowStatus status;
  final double? progress;
  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final current = status == _RowStatus.playing || status == _RowStatus.paused;
    final surface = current ? tokens.quranSoft : tokens.pageBackground;
    final success = tokens.readableOn(tokens.successColor, surface);
    final (Widget lead, String word, Color wordColor) = switch (status) {
      _RowStatus.heard => (
        Icon(Icons.check_circle_outline_rounded, color: success),
        l10n.quranQueueHeard,
        tokens.textSecondary,
      ),
      _RowStatus.playing => (
        QuranAudioEqualizer(color: tokens.quranInk, playing: playing),
        l10n.quranQueuePlaying,
        tokens.quranInk,
      ),
      _RowStatus.paused => (
        Icon(Icons.pause_circle_outline_rounded, color: tokens.quranInk),
        l10n.quranQueuePaused,
        tokens.quranInk,
      ),
      _RowStatus.skipped => (
        Icon(Icons.block_rounded, color: tokens.textMuted),
        l10n.quranQueueSkipped,
        tokens.textMuted,
      ),
      _RowStatus.left => (
        Icon(Icons.play_circle_outline_rounded, color: tokens.quranInk),
        l10n.quranQueueLeft,
        tokens.textSecondary,
      ),
    };
    final ayah = context.qn(clip.ref.ayah);
    return Semantics(
      button: true,
      selected: current,
      label: [
        l10n.quranAyahNumberLabel(ayah),
        word,
        if (notOffline) l10n.quranQueueNotOffline,
      ].join(', '),
      hint: l10n.quranQueuePlayAyah(ayah),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.tokens.pagePadding / 2,
              ),
              decoration: BoxDecoration(
                border: current
                    ? null
                    : Border(bottom: BorderSide(color: tokens.dividerColor)),
              ),
              child: Row(
                children: [
                  SizedBox(width: 40, child: Center(child: lead)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.quranAyahNumberLabel(ayah),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (notOffline)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: AppSpacing.sm,
                                ),
                                child: Icon(
                                  Icons.cloud_outlined,
                                  size: 18,
                                  color: tokens.textMuted,
                                  semanticLabel: l10n.quranQueueNotOffline,
                                ),
                              ),
                            Text(
                              word,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: wordColor,
                                fontWeight: current
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        if (current) ...[
                          const SizedBox(height: AppSpacing.xs),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              // Never the endless kind: 0 until the
                              // length is known.
                              value: progress ?? 0,
                              minHeight: 5,
                              color: tokens.quranAccent,
                              backgroundColor: tokens.progressTrack,
                            ),
                          ),
                        ],
                      ],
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
