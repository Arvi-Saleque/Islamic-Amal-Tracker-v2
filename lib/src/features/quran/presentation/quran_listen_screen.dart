import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../../shared/widgets/navigation/premium_bottom_nav_bar.dart';
import '../data/quran_audio_library.dart';
import '../data/quran_audio_player.dart';
import '../data/quran_audio_prefs.dart';
import '../data/quran_audio_service.dart';
import '../data/quran_repository.dart';
import '../domain/quran_audio.dart';
import '../domain/quran_models.dart';
import '../domain/quran_reading_time.dart';
import 'quran_audio_player_screen.dart';
import 'quran_audio_downloads_screen.dart';
import 'quran_l10n.dart';
import 'widgets/quran_audio_reciter_sheet.dart';
import 'widgets/quran_audio_surah_sheet.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_star_badge.dart';

/// Opens "তিলাওয়াত শুনুন" inside the current tab (the bottom bar stays).
Future<void> openQuranListen(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const QuranListenScreen()));

/// "তিলাওয়াত শুনুন" (audio UI Scene 02, docs/notes/quran-audio-ui.md): where
/// the listener stopped last time, and a new recitation: surah, whole
/// surah or some ayahs, reciter, "শোনা শুরু করুন", and the downloads.
/// Repeat, speed, pauses and the sleep timer are not here; they belong to
/// the player (Scenes 05-10). It plays through the app's one shared
/// listening player; nothing starts by itself.
class QuranListenScreen extends ConsumerStatefulWidget {
  const QuranListenScreen({super.key});

  /// How many of these pages are open (for the media notification's tap).
  static int openCount = 0;

  @override
  ConsumerState<QuranListenScreen> createState() => _QuranListenScreenState();
}

class _QuranListenScreenState extends ConsumerState<QuranListenScreen> {
  late final QuranAudioHost _host = ref.read(quranAudioHostProvider);
  late QuranAudioController? _player = _host.current;
  final _scroll = ScrollController();
  final _from = TextEditingController();
  final _to = TextEditingController();

  /// The last session on this phone, shown while nothing is loaded.
  QuranAudioSession? _last;
  int? _surah;
  bool _whole = true;
  QuranAudioChoice _choice = const QuranAudioChoice();
  bool _starting = false;
  QuranAudioStatus? _lastStatus;

  @override
  void initState() {
    super.initState();
    QuranListenScreen.openCount++;
    _from.addListener(_changed);
    _to.addListener(_changed);
    _player?.addListener(_onPlayer);
    _lastStatus = _player?.value.status;
    final range = _player?.value.plan?.range;
    if (range != null) _surah = range.start.surah;
    unawaited(_loadLast());
    unawaited(
      ref.read(quranAudioChoiceStoreProvider).load().then((c) {
        if (mounted) setState(() => _choice = c);
      }),
    );
  }

  @override
  void dispose() {
    // Playback goes on (shared player, media notification).
    QuranListenScreen.openCount--;
    _player?.removeListener(_onPlayer);
    _scroll.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  Future<void> _loadLast() async {
    final last = await _host.store.load();
    if (!mounted) return;
    setState(() {
      _last = last;
      if (_surah == null && last != null) _surah = last.surah;
    });
  }

  /// When playback is stopped (here, on the lock screen or by the sleep
  /// timer), the card goes back to the saved session.
  void _onPlayer() {
    final status = _player?.value.status;
    if (status == QuranAudioStatus.idle && _lastStatus != status) {
      unawaited(_loadLast());
    }
    _lastStatus = status;
  }

  QuranAudioLabels get _labels => QuranAudioLabels(bangla: context.isBangla);

  Future<QuranAudioController> _obtain() async {
    final nav = Navigator.of(context, rootNavigator: true);
    final player = await _host.obtain(_labels);
    // The media notification opens the full player (Scene 05).
    quranAudioOpenPlayerOnNotificationTap(_host, nav);
    if (_player != player) {
      _player?.removeListener(_onPlayer);
      player.addListener(_onPlayer);
      if (mounted) setState(() => _player = player);
    }
    return player;
  }

  /// The phone's own files first (download > cache > stream); if the file
  /// store can't be opened, the range streams.
  Future<QuranAudioPlan> _local(QuranAudioPlan plan) async {
    try {
      final lib = await ref.read(quranAudioLibraryProvider.future);
      return (await lib.resolve(plan)).plan;
    } on Object {
      return plan;
    }
  }

  int _surahOf(QuranData data) => (_surah ?? 1).clamp(1, data.surahs.length);

  /// The ayahs chosen now, or why they can't be played.
  ({int from, int to, String? error}) _range(QuranData data) {
    final l10n = AppLocalizations.of(context);
    final count = data.surah(_surahOf(data)).ayahCount;
    if (_whole) return (from: 1, to: count, error: null);
    final from = int.tryParse(AppNumberFormatter.normalizeDigits(_from.text));
    final to = int.tryParse(AppNumberFormatter.normalizeDigits(_to.text));
    if (from == null || to == null) {
      return (from: 1, to: count, error: l10n.quranListenNeedBoth);
    }
    if (from < 1 || to < 1 || from > count || to > count) {
      return (
        from: 1,
        to: count,
        error: l10n.quranListenAyahLimits(context.qn(count)),
      );
    }
    if (from > to) return (from: 1, to: count, error: l10n.quranListenOrder);
    return (from: from, to: to, error: null);
  }

  void _setAyahs(int from, int to) {
    _from.text = context.qn(from);
    _to.text = context.qn(to);
  }

  Future<void> _pickSurah(QuranData data) async {
    final picked = await showQuranAudioSurahSheet(
      context,
      selected: _surahOf(data),
      choice: _choice,
    );
    if (picked == null || !mounted) return;
    setState(() {
      // A new surah starts from its whole range again.
      if (picked != _surah) _setAyahs(1, data.surah(picked).ayahCount);
      _surah = picked;
    });
  }

  Future<void> _pickReciter(QuranData data) async {
    final r = _range(data);
    final picked = await showQuranAudioReciterSheet(
      context,
      choice: _choice,
      surah: _surahOf(data),
      from: r.from,
      to: r.to,
    );
    if (picked != null && mounted) setState(() => _choice = picked);
  }

  void _setWhole(QuranData data, bool whole) => setState(() {
    if (!whole && _whole && _from.text.isEmpty) {
      _setAyahs(1, data.surah(_surahOf(data)).ayahCount);
    }
    _whole = whole;
  });

  Future<void> _start(QuranData data) async {
    final r = _range(data);
    if (r.error != null || _starting) return;
    final surah = _surahOf(data);
    final plan = planQuranAudio(
      data: data,
      start: QuranRef(surah, r.from),
      end: QuranRef(surah, r.to),
      reciterId: _choice.reciterId,
      quality: _choice.quality,
    );
    if (!plan.isValid) {
      _say(AppLocalizations.of(context).quranListenCouldNotStart);
      return;
    }
    setState(() => _starting = true);
    try {
      final player = await _obtain();
      await player.start(await _local(plan));
      if (mounted) unawaited(openQuranAudioPlayer(context));
    } on Object {
      if (mounted) _say(AppLocalizations.of(context).quranListenCouldNotStart);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _resume(QuranData data, QuranAudioSession last) async {
    final plan = planQuranAudio(
      data: data,
      start: last.start,
      end: last.end,
      reciterId: last.reciterId,
      quality: last.quality,
    );
    if (!plan.isValid) return;
    final at = last.resumePoint(plan);
    try {
      final player = await _obtain();
      await player.start(
        await _local(plan),
        fromClip: at.clip,
        position: at.position,
      );
      if (mounted) unawaited(openQuranAudioPlayer(context));
    } on Object {
      if (mounted) _say(AppLocalizations.of(context).quranListenCouldNotStart);
    }
  }

  void _say(String text) => ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dataAsync = ref.watch(quranDataProvider);
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        bottom: false,
        child: dataAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Text(
              AppLocalizations.of(context).quranLoadError,
              style: TextStyle(color: tokens.textSecondary),
            ),
          ),
          data: (data) => switch (_player) {
            final player? => ValueListenableBuilder<QuranAudioState>(
              valueListenable: player,
              builder: (context, state, _) => _body(context, data, state),
            ),
            null => _body(context, data, const QuranAudioState()),
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, QuranData data, QuranAudioState state) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final surah = data.surah(_surahOf(data));
    final range = _range(data);
    final reciter = _choice.reciter;
    final live =
        state.plan?.range != null && state.status != QuranAudioStatus.idle;
    final count = range.to - range.from + 1;
    final minutes = quranMinutesBetween(
      data,
      data.indexOf(QuranRef(surah.number, range.from)),
      data.indexOf(QuranRef(surah.number, range.to)),
    );

    return ListView(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        0,
        tokens.pagePadding,
        kIamBottomNavHeight + kIamFabNavGap + 16,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Row(
            children: [
              if (Navigator.of(context).canPop())
                IconButton(
                  tooltip: l10n.quranBack,
                  onPressed: () => Navigator.of(context).maybePop(),
                  color: tokens.textPrimary,
                  icon: const BackButtonIcon(),
                ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  l10n.quranListenTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (live)
          _SessionCard(
            key: const Key('audio-live-card'),
            title: state.status == QuranAudioStatus.ended
                ? l10n.quranListenFinished
                : l10n.quranListenNowPlaying,
            surah: state.plan!.range!.start.surah,
            meta: [
              _clipLabel(context, state),
              _reciterName(context, state.plan!.reciterId),
            ].join(' · '),
            progress: _liveProgress(state),
            playing:
                state.status == QuranAudioStatus.playing ||
                state.status == QuranAudioStatus.buffering ||
                state.status == QuranAudioStatus.loading,
            onPlay: () => unawaited(_player?.playPause()),
            onOpen: () => unawaited(openQuranAudioPlayer(context)),
          )
        else if (_last case final last?)
          _SessionCard(
            key: const Key('audio-resume-card'),
            title: l10n.quranListenLastSession,
            surah: last.surah,
            meta: [
              last.isBismillah
                  ? l10n.quranListenBismillah
                  : l10n.quranAyahNumberLabel(context.qn(last.ref.ayah)),
              _reciterName(context, last.reciterId),
            ].join(' · '),
            progress: _savedProgress(data, last),
            playing: false,
            onPlay: () => unawaited(_resume(data, last)),
          ),
        if (live || _last != null) const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.quranListenNew,
          style: theme.textTheme.titleLarge?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: tokens.borderColor),
          ),
          child: Padding(
            padding: EdgeInsets.all(tokens.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Label(l10n.quranListenSurah),
                _FieldButton(
                  key: const Key('audio-pick-surah'),
                  leading: QuranStarBadge(
                    label: context.qn(surah.number),
                    color: tokens.quranInk,
                    size: 40,
                    textStyle: theme.textTheme.labelMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  title: context.surahName(surah.number),
                  subtitle: l10n.quranAyahCount(context.qn(surah.ayahCount)),
                  onTap: () => unawaited(_pickSurah(data)),
                ),
                const SizedBox(height: AppSpacing.md),
                _RangeToggle(
                  whole: _whole,
                  onChanged: (whole) => _setWhole(data, whole),
                ),
                if (!_whole) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _AyahInput(
                          key: const Key('audio-from'),
                          label: l10n.quranListenFromAyah,
                          controller: _from,
                          invalid: range.error != null,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _AyahInput(
                          key: const Key('audio-to'),
                          label: l10n.quranListenToAyah,
                          controller: _to,
                          invalid: range.error != null,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(
                  range.error ??
                      l10n.quranListenRangeSummary(
                        context.qn(count),
                        context.qn(minutes),
                      ),
                  key: const Key('audio-range-summary'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: range.error != null
                        ? tokens.readableOn(
                            tokens.dangerColor,
                            tokens.cardBackground,
                          )
                        : tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _Label(l10n.quranListenReciter),
                _FieldButton(
                  key: const Key('audio-pick-reciter'),
                  leading: Icon(Icons.mic_none_rounded, color: tokens.quranInk),
                  title: context.isBangla ? reciter.nameBn : reciter.nameEn,
                  subtitle: l10n.quranAudioKbps(
                    context.qn(_choice.quality.kbps),
                  ),
                  onTap: () => unawaited(_pickReciter(data)),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  key: const Key('audio-start'),
                  onPressed: range.error != null || _starting
                      ? null
                      : () => unawaited(_start(data)),
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.quranAccent,
                    foregroundColor: tokens.quranOnAccent,
                    disabledBackgroundColor: tokens.progressTrack,
                    disabledForegroundColor: tokens.textMuted,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: _starting
                      ? SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: tokens.quranOnAccent,
                          ),
                        )
                      : const Icon(Icons.play_arrow_rounded, size: 28),
                  label: Text(
                    l10n.quranListenStart,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: range.error != null
                          ? tokens.textMuted
                          : tokens.quranOnAccent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _FieldButton(
          key: const Key('audio-downloads'),
          leading: Icon(Icons.download_rounded, color: tokens.quranInk),
          title: l10n.quranListenDownloaded,
          trailing: Icons.chevron_right_rounded,
          card: true,
          onTap: () => unawaited(openQuranAudioDownloads(context, saved: true)),
        ),
      ],
    );
  }

  String _reciterName(BuildContext context, String id) {
    final r = quranReciterById(id);
    if (r == null) return id;
    return context.isBangla ? r.nameBn : r.nameEn;
  }

  String _clipLabel(BuildContext context, QuranAudioState state) {
    final clip = state.clip;
    final l10n = AppLocalizations.of(context);
    if (clip == null) return '';
    if (clip.isBismillah) return l10n.quranListenBismillah;
    return l10n.quranAyahNumberLabel(context.qn(clip.ref.ayah));
  }

  double _liveProgress(QuranAudioState state) {
    final plan = state.plan!;
    if (state.status == QuranAudioStatus.ended) return 1;
    final total = plan.ayahCount;
    if (total == 0) return 0;
    var at = 0;
    for (var i = 0; i < state.index && i < plan.clips.length; i++) {
      if (!plan.clips[i].isBismillah) at++;
    }
    return (at / total).clamp(0.0, 1.0);
  }

  double _savedProgress(QuranData data, QuranAudioSession last) {
    if (last.finished) return 1;
    if (!data.isValid(last.start) ||
        !data.isValid(last.end) ||
        !data.isValid(last.ref)) {
      return 0;
    }
    final first = data.indexOf(last.start);
    final total = data.indexOf(last.end) - first + 1;
    if (total <= 0) return 0;
    return ((data.indexOf(last.ref) - first) / total).clamp(0.0, 1.0);
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: context.tokens.textPrimary,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// A field that opens a sheet or a page: icon, divider, words, arrow.
class _FieldButton extends StatelessWidget {
  const _FieldButton({
    required this.leading,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing = Icons.keyboard_arrow_down_rounded,
    this.card = false,
    super.key,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final IconData trailing;
  final bool card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(card ? tokens.cardRadius : 16);
    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: card
              ? tokens.borderColor
              : tokens.quranAccent.withValues(alpha: 0.45),
        ),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                SizedBox(width: 40, child: Center(child: leading)),
                Container(
                  width: 1,
                  height: 32,
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  color: tokens.quranAccent.withValues(alpha: 0.4),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle case final s?)
                        Text(
                          s,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(trailing, color: tokens.quranInk),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "সম্পূর্ণ সূরা" | "নির্দিষ্ট আয়াত".
class _RangeToggle extends StatelessWidget {
  const _RangeToggle({required this.whole, required this.onChanged});

  final bool whole;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleHalf(
              key: const Key('audio-whole'),
              label: l10n.quranListenWholeSurah,
              selected: whole,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _ToggleHalf(
              key: const Key('audio-some'),
              label: l10n.quranListenAyahRange,
              selected: !whole,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleHalf extends StatelessWidget {
  const _ToggleHalf({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? tokens.quranSoft : tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Icon(Icons.check_rounded, size: 20, color: tokens.quranInk),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: selected
                            ? tokens.textPrimary
                            : tokens.textSecondary,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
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

/// An ayah number box that takes Bangla or English digits.
class _AyahInput extends StatelessWidget {
  const _AyahInput({
    required this.label,
    required this.controller,
    required this.invalid,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final bool invalid;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );
    final edge = invalid
        ? tokens.readableOn(tokens.dangerColor, tokens.cardBackground)
        : tokens.quranAccent.withValues(alpha: 0.45);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[0-9০-৯]')),
            LengthLimitingTextInputFormatter(3),
          ],
          style: theme.textTheme.titleLarge?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            semanticCounterText: label,
            filled: true,
            fillColor: tokens.cardBackground,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            border: border(edge),
            enabledBorder: border(edge),
            focusedBorder: border(invalid ? edge : tokens.quranAccent, 1.6),
          ),
        ),
      ],
    );
  }
}

/// "সর্বশেষ শুনছিলেন" / "এখন শুনছেন": surah, ayah and reciter, how far
/// into the range, and one round play / pause button.
class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.title,
    required this.surah,
    required this.meta,
    required this.progress,
    required this.playing,
    required this.onPlay,
    this.onOpen,
    super.key,
  });

  /// Opens the full player (the live card only).
  final VoidCallback? onOpen;
  final String title;
  final int surah;
  final String meta;
  final double progress;
  final bool playing;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final card = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Stack(
        children: [
          // The same mosque picture as the Quran page's top card.
          PositionedDirectional(
            end: 0,
            top: 0,
            bottom: 0,
            width: 190,
            child: ExcludeSemantics(
              child: Opacity(
                opacity: 0.3,
                child: ShaderMask(
                  // Only the mask's opacity counts (dstIn), not its colour.
                  shaderCallback: (rect) => LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      tokens.textPrimary.withValues(alpha: 0),
                      tokens.textPrimary,
                    ],
                    stops: const [0.0, 0.6],
                  ).createShader(rect),
                  blendMode: BlendMode.dstIn,
                  child: Image.asset(
                    'assets/images/home/cover.webp',
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: tokens.quranInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        l10n.quranSurahName(context.surahName(surah)),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      Text(
                        meta,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          color: tokens.quranAccent,
                          backgroundColor: tokens.borderColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Tooltip(
                  message: playing
                      ? l10n.quranListenPause
                      : l10n.quranListenResume,
                  child: Material(
                    key: const Key('audio-session-play'),
                    color: tokens.quranAccent,
                    shape: CircleBorder(
                      side: BorderSide(color: tokens.cardBackground, width: 3),
                    ),
                    elevation: 2,
                    shadowColor: tokens.shadowColor,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onPlay,
                      child: SizedBox.square(
                        dimension: 60,
                        child: Icon(
                          playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 34,
                          color: tokens.quranOnAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final open = onOpen;
    if (open == null) return card;
    return Semantics(
      button: true,
      hint: l10n.quranMiniOpen,
      child: GestureDetector(
        key: const Key('audio-live-open'),
        onTap: open,
        child: card,
      ),
    );
  }
}
