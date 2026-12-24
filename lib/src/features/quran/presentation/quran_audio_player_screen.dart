import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../data/quran_audio_library.dart';
import '../data/quran_audio_player.dart';
import '../data/quran_audio_prefs.dart';
import '../data/quran_audio_service.dart';
import '../data/quran_playlist_player.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../data/quran_translation_repository.dart';
import '../domain/quran_audio.dart';
import '../domain/quran_display.dart';
import '../domain/quran_models.dart';
import 'quran_audio_downloads_screen.dart';
import 'quran_audio_ui_common.dart';
import 'quran_l10n.dart';
import 'quran_playlist_screen.dart';
import 'quran_story_screen.dart';
import 'widgets/quran_audio_control_sheets.dart';
import 'widgets/quran_audio_download_sheet.dart';
import 'widgets/quran_audio_queue_sheet.dart';
import 'widgets/quran_audio_reciter_sheet.dart';
import 'widgets/quran_playlist_player_parts.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_star_badge.dart';
import 'widgets/quran_translation_view.dart';

/// Opens the full player over everything (no bottom bar), unless one is
/// open already. It only shows the shared session; it never starts or
/// restarts playback.
Future<void> openQuranAudioPlayer(BuildContext context) async {
  if (QuranAudioUi.fullPlayerOpen.value > 0) return;
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: QuranAudioPlayerScreen.routeName),
      builder: (_) => const QuranAudioPlayerScreen(),
    ),
  );
}

/// Starts [plan] on the one shared player, with the phone's own files
/// first (download > cache > stream), and opens the full player. Used by
/// the saved recitations (batch 4) and the completion sheet (batch 5).
/// False when it could not start.
Future<bool> startQuranAudioRange(
  BuildContext context,
  WidgetRef ref,
  QuranAudioPlan plan, {
  int fromClip = 0,
  Set<int> skip = const {},
  Set<int> heard = const {},
}) async {
  if (!plan.isValid) return false;
  final host = ref.read(quranAudioHostProvider);
  final nav = Navigator.of(context, rootNavigator: true);
  try {
    final controller = await host.obtain(
      QuranAudioLabels(bangla: context.isBangla),
    );
    quranAudioOpenPlayerOnNotificationTap(host, nav);
    var resolved = plan;
    try {
      final lib = await ref.read(quranAudioLibraryProvider.future);
      resolved = (await lib.resolve(plan)).plan;
    } on Object {
      resolved = plan;
    }
    await controller.start(
      resolved,
      fromClip: fromClip,
      skip: skip,
      heard: heard,
    );
  } on Object {
    return false;
  }
  if (context.mounted) unawaited(openQuranAudioPlayer(context));
  return true;
}

/// Makes a tap on the media notification open the full player.
void quranAudioOpenPlayerOnNotificationTap(
  QuranAudioHost host,
  NavigatorState rootNavigator,
) {
  host.onNotificationTap = () {
    if (!rootNavigator.mounted) return;
    if (QuranAudioUi.fullPlayerOpen.value > 0) return;
    unawaited(
      rootNavigator.push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: QuranAudioPlayerScreen.routeName),
          builder: (_) => const QuranAudioPlayerScreen(),
        ),
      ),
    );
  };
}

/// "তিলাওয়াত চলছে" (audio UI Scene 05): the ayah being recited with its
/// meaning, the seek bar and ⏮ ▶ ⏭, and repeat, speed, timer and the
/// ayah list. Closing it (⌄ or back) leaves playback going; the mini
/// player (Scene 12) shows it again.
class QuranAudioPlayerScreen extends ConsumerStatefulWidget {
  const QuranAudioPlayerScreen({super.key});

  static const routeName = 'quran-audio-player';

  @override
  ConsumerState<QuranAudioPlayerScreen> createState() =>
      _QuranAudioPlayerScreenState();
}

class _QuranAudioPlayerScreenState
    extends ConsumerState<QuranAudioPlayerScreen> {
  late final QuranAudioHost _host = ref.read(quranAudioHostProvider);

  @override
  void initState() {
    super.initState();
    QuranAudioUi.fullPlayerOpen.value++;
  }

  @override
  void dispose() {
    // Playback goes on; only the screen closes.
    QuranAudioUi.fullPlayerOpen.value--;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: ValueListenableBuilder<QuranAudioController?>(
          valueListenable: _host.controllerListenable,
          builder: (context, controller, _) {
            final c = controller ?? _host.current;
            if (c == null) return const _Nothing();
            return ValueListenableBuilder<QuranAudioState>(
              valueListenable: c,
              builder: (context, state, _) => quranAudioActive(state)
                  ? _PlayerBody(controller: c, state: state)
                  : const _Nothing(),
            );
          },
        ),
      ),
    );
  }
}

class _Nothing extends StatelessWidget {
  const _Nothing();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IconButton(
            tooltip: l10n.quranPlayerMinimize,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(Icons.expand_more_rounded, color: tokens.textPrimary),
          ),
        ),
        Expanded(
          child: Center(
            child: Text(
              l10n.quranPlayerNothing,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: tokens.textSecondary),
            ),
          ),
        ),
      ],
    );
  }
}

class _PlayerBody extends ConsumerWidget {
  const _PlayerBody({required this.controller, required this.state});

  final QuranAudioController controller;
  final QuranAudioState state;

  /// A playlist (or a collection or bookmarks in order) in another
  /// recording, at the same item and ayah; the listener's usual choice
  /// stays as it is.
  Future<void> _changeQueueReciter(BuildContext context, WidgetRef ref) async {
    final plan = state.plan!;
    final clip = state.clip ?? plan.clips.first;
    final picked = await showQuranAudioReciterSheet(
      context,
      choice: QuranAudioChoice(
        reciterId: plan.reciterId,
        quality: plan.quality,
      ),
      surah: clip.ref.surah,
      from: clip.ref.ayah,
      to: clip.ref.ayah,
      remember: false,
    );
    if (picked == null || !context.mounted) return;
    if (picked.reciterId == plan.reciterId && picked.quality == plan.quality) {
      return;
    }
    final ok = await ref
        .read(quranPlaylistPlayerProvider)
        .changeRecording(picked.reciterId, picked.quality);
    if (!ok && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).quranPlayerReciterFailed),
        ),
      );
    }
  }

  Future<void> _changeReciter(BuildContext context, WidgetRef ref) async {
    final plan = state.plan!;
    if (plan.isPlaylist) return _changeQueueReciter(context, ref);
    final range = plan.range!;
    final picked = await showQuranAudioReciterSheet(
      context,
      choice: QuranAudioChoice(
        reciterId: plan.reciterId,
        quality: plan.quality,
      ),
      surah: range.start.surah,
      from: range.start.ayah,
      to: range.isOneSurah
          ? range.end.ayah
          : (ref
                    .read(quranDataProvider)
                    .value
                    ?.surah(range.start.surah)
                    .ayahCount ??
                range.start.ayah),
    );
    if (picked == null || !context.mounted) return;
    if (picked.reciterId == plan.reciterId && picked.quality == plan.quality) {
      return;
    }
    final data = ref.read(quranDataProvider).value;
    if (data == null) return;
    final fresh = controller.value;
    final next = planQuranAudio(
      data: data,
      start: range.start,
      end: range.end,
      reciterId: picked.reciterId,
      quality: picked.quality,
      withBismillah: plan.withBismillah,
    );
    if (!next.isValid || next.clips.isEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).quranPlayerReciterFailed),
        ),
      );
      return;
    }
    // The same place in the new recording, from the start of that ayah.
    final now = fresh.clip;
    var at = 0;
    if (now != null) {
      for (var i = 0; i < next.clips.length; i++) {
        if (next.clips[i].ref == now.ref &&
            next.clips[i].isBismillah == now.isBismillah) {
          at = i;
          break;
        }
      }
    }
    var resolved = next;
    try {
      final lib = await ref.read(quranAudioLibraryProvider.future);
      resolved = (await lib.resolve(next)).plan;
    } on Object {
      resolved = next;
    }
    await controller.start(
      resolved,
      fromClip: at,
      keepSleepTimer: true,
      play: quranAudioPlaying(fresh) || fresh.status == QuranAudioStatus.ended,
    );
  }

  Future<void> _openDownload(BuildContext context, WidgetRef ref) async {
    final plan = state.plan;
    final queue = plan?.queue;
    // A saved playlist downloads on its own page (its shared files).
    if (queue != null) {
      if (queue.source.isTransient) return;
      await Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => QuranPlaylistScreen(id: queue.playlistId),
        ),
      );
      return;
    }
    final range = plan?.range;
    if (plan == null || range == null) return;
    final clip = state.clip;
    await showQuranAudioDownloadSheet(
      context,
      reciterId: plan.reciterId,
      quality: plan.quality,
      range: range,
      current: clip == null || clip.isBismillah ? null : clip.ref,
      onOpenDownloads: () => unawaited(openQuranAudioDownloads(context)),
      onPlayOffline: (r, quality) {
        final data = ref.read(quranDataProvider).value;
        if (data == null) return;
        unawaited(
          startQuranAudioRange(
            context,
            ref,
            planQuranAudio(
              data: data,
              start: r.start,
              end: r.end,
              reciterId: plan.reciterId,
              quality: quality,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final plan = state.plan!;
    final range = plan.range;
    final queue = plan.queue;
    final data = ref.watch(quranDataProvider).value;
    final clip = state.clip ?? plan.clips.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Row(
            children: [
              IconButton(
                key: const Key('audio-player-minimize'),
                tooltip: l10n.quranPlayerMinimize,
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(
                  Icons.expand_more_rounded,
                  size: 32,
                  color: tokens.textPrimary,
                ),
              ),
              Expanded(
                child: Text(
                  state.inGap
                      ? l10n.quranPracticeTitle
                      : quranAudioStatusLabel(context, state),
                  key: const Key('audio-player-status'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (queue == null || !queue.source.isTransient)
                IconButton(
                  key: const Key('audio-player-download'),
                  tooltip: l10n.quranPlayerDownload,
                  onPressed: () => unawaited(_openDownload(context, ref)),
                  icon: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.quranInk, width: 1.4),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        Icons.download_rounded,
                        size: 22,
                        color: tokens.quranInk,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        _Heading(
          title: queue != null
              ? quranQueueTitle(context, queue)
              : range!.isOneSurah
              ? context.surahName(range.start.surah)
              : context.rangeLabel(range),
          subtitle: queue != null
              ? context.surahName(clip.ref.surah)
              : range!.isOneSurah
              ? quranAyahsLabel(context, range)
              : null,
          reciterId: plan.reciterId,
          onReciter: () => unawaited(_changeReciter(context, ref)),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            child: data == null
                ? const Center(child: CircularProgressIndicator())
                : _AyahCard(data: data, state: state),
          ),
        ),
        if (state.status == QuranAudioStatus.error)
          _ErrorLine(controller: controller, state: state),
        if (state.options.ayahPlays != 1 || state.options.rangePlays != 1)
          QuranRepeatProgress(state: state),
        // In a pause between recitations: the practice countdown (07).
        if (state.inGap) ...[
          const SizedBox(height: AppSpacing.sm),
          QuranPracticePanel(controller: controller, state: state),
        ] else ...[
          _SeekBar(controller: controller, state: state),
          _Controls(controller: controller, state: state),
          if (queue != null)
            QuranPlaylistEntryNav(controller: controller, state: state),
        ],
        Padding(
          padding: EdgeInsets.fromLTRB(
            tokens.pagePadding,
            AppSpacing.sm,
            tokens.pagePadding,
            AppSpacing.md,
          ),
          child: _Toolbar(
            state: state,
            onRepeat: () => unawaited(
              showQuranRepeatSheet(context, controller: controller),
            ),
            onSpeed: () =>
                unawaited(showQuranSpeedSheet(context, controller: controller)),
            onTimer: () =>
                unawaited(showQuranSleepSheet(context, controller: controller)),
            onAyahs: () => unawaited(
              queue != null
                  ? showQuranPlaylistItemsSheet(context, controller: controller)
                  : showQuranAudioQueueSheet(context, controller: controller),
            ),
          ),
        ),
      ],
    );
  }
}

/// Surah, range and reciter, with the mosque picture faded in.
class _Heading extends StatelessWidget {
  const _Heading({
    required this.title,
    required this.subtitle,
    required this.reciterId,
    required this.onReciter,
  });

  /// The surah or range, or the playlist's name.
  final String title;
  final String? subtitle;
  final String reciterId;
  final VoidCallback onReciter;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      child: Stack(
        children: [
          PositionedDirectional(
            end: 0,
            top: 0,
            bottom: 0,
            width: 170,
            child: ExcludeSemantics(
              child: Opacity(
                opacity: 0.28,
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
            padding: EdgeInsets.fromLTRB(
              tokens.pagePadding,
              AppSpacing.xs,
              tokens.pagePadding,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  key: const Key('audio-player-title'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle case final s?)
                  Text(
                    s,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                InkWell(
                  key: const Key('audio-player-reciter'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: onReciter,
                  child: Semantics(
                    button: true,
                    hint: l10n.quranPlayerChangeReciter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.mic_none_rounded,
                            size: 20,
                            color: tokens.quranInk,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              quranReciterName(context, reciterId),
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: tokens.textSecondary,
                          ),
                        ],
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
  }
}

/// The ayah being recited: its number, where it is in the range, its
/// Arabic text and meaning (the reader's own font, size and translations).
class _AyahCard extends ConsumerStatefulWidget {
  const _AyahCard({required this.data, required this.state});

  final QuranData data;
  final QuranAudioState state;

  @override
  ConsumerState<_AyahCard> createState() => _AyahCardState();
}

class _AyahCardState extends ConsumerState<_AyahCard> {
  final _scroll = ScrollController();
  int? _shownClip;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _AyahCard old) {
    super.didUpdateWidget(old);
    // A new ayah starts at its top.
    if (widget.state.index != _shownClip && _scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final data = widget.data;
    final state = widget.state;
    final plan = state.plan!;
    final clip = state.clip ?? plan.clips.first;
    _shownClip = state.index;
    final count = plan.ayahCount;
    final place = quranAyahPlace(plan, state.index);
    final index = data.indexOf(clip.ref);
    final parts = ayahDisplayParts(data, index);

    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final look = QuranTextLook(
      font: prefs.effectiveFont,
      fontSize: (quranStoryFontSize(prefs.fontSizeOr(app)) * 0.85)
          .clamp(28.0, 60.0)
          .toDouble(),
      lineHeight: 2.0,
    );
    final translations = ref.watch(quranShownTranslationsProvider);

    return DecoratedBox(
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
            Row(
              children: [
                QuranStarBadge(
                  label: context.qn(clip.ref.ayah),
                  color: tokens.quranInk,
                  size: 44,
                  textStyle: theme.textTheme.labelLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Container(
                  width: 1,
                  height: 30,
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  color: tokens.borderColor,
                ),
                Expanded(
                  child: Text(
                    quranClipLabel(context, clip),
                    key: const Key('audio-player-ayah'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    l10n.quranPlayerPositionOf(
                      quranOrdinal(context, place),
                      context.qn(count),
                    ),
                    key: const Key('audio-player-place'),
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _RangeProgress(place: place, count: count),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Scrollbar(
                  key: ValueKey(state.index),
                  controller: _scroll,
                  child: SingleChildScrollView(
                    key: const Key('audio-player-ayah-scroll'),
                    controller: _scroll,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          look.display(
                            clip.isBismillah
                                ? (parts.bismillah ?? parts.body)
                                : parts.body,
                          ),
                          key: const Key('audio-player-arabic'),
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          locale: const Locale('ar'),
                          style: look.style(tokens.textPrimary),
                        ),
                        if (!clip.isBismillah && translations.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          _Ornament(color: tokens.quranAccent),
                          const SizedBox(height: AppSpacing.sm),
                          QuranAyahTranslations(
                            index: index,
                            translations: translations,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ─── ◇ ───
class _Ornament extends StatelessWidget {
  const _Ornament({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      children: [
        const Spacer(),
        Expanded(flex: 3, child: Divider(color: color, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Transform.rotate(
            angle: 0.785,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(border: Border.all(color: color)),
            ),
          ),
        ),
        Expanded(flex: 3, child: Divider(color: color, thickness: 1)),
        const Spacer(),
      ],
    ),
  );
}

/// Where the ayah is in the range: one segment per ayah for short ranges,
/// one bar for long ones. Separate from the seek bar (inside the ayah).
class _RangeProgress extends StatelessWidget {
  const _RangeProgress({required this.place, required this.count});

  final int place;
  final int count;

  static const maxSegments = 20;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (count > maxSegments) {
      return ClipRRect(
        key: const Key('audio-range-bar'),
        borderRadius: BorderRadius.circular(3),
        child: LinearProgressIndicator(
          value: count == 0 ? 0 : place / count,
          minHeight: 5,
          color: tokens.quranAccent,
          backgroundColor: tokens.progressTrack,
        ),
      );
    }
    return ExcludeSemantics(
      child: Row(
        key: const Key('audio-range-segments'),
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: i < place ? tokens.quranAccent : tokens.progressTrack,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// An ayah that failed on every source: retry or skip it (the recovery
/// sheet comes in audio UI batch 5).
class _ErrorLine extends StatelessWidget {
  const _ErrorLine({required this.controller, required this.state});

  final QuranAudioController controller;
  final QuranAudioState state;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final plan = state.plan!;
    final failed = state.errorIndex ?? state.index;
    final clip = plan.clips[failed.clamp(0, plan.clips.length - 1)];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.sm,
        tokens.pagePadding,
        0,
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          Text(
            l10n.quranPlayerErrorAyah(context.qn(clip.ref.ayah)),
            style: TextStyle(
              color: tokens.readableOn(
                tokens.dangerColor,
                tokens.pageBackground,
              ),
            ),
          ),
          TextButton(
            onPressed: () => unawaited(controller.retry()),
            child: Text(l10n.quranPlayerRetry),
          ),
          if (controller.canSkipFailed)
            TextButton(
              onPressed: () => unawaited(controller.skipFailed()),
              child: Text(l10n.quranPlayerSkip),
            ),
        ],
      ),
    );
  }
}

/// The seek bar of the ayah now playing, with the real time and length.
/// While dragging it shows the dragged place, so it never jumps back.
class _SeekBar extends StatefulWidget {
  const _SeekBar({required this.controller, required this.state});

  final QuranAudioController controller;
  final QuranAudioState state;

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final s = widget.state;
    final total = s.inGap ? null : s.duration;
    final max = (total?.inMilliseconds ?? 0).toDouble();
    final pos = s.inGap ? 0.0 : s.position.inMilliseconds.toDouble();
    final value = (_drag ?? pos).clamp(0.0, max <= 0 ? 0.0 : max);
    final canSeek = max > 0 && s.status != QuranAudioStatus.error;
    final small = theme.textTheme.bodySmall?.copyWith(
      color: tokens.textSecondary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: tokens.quranAccent,
              inactiveTrackColor: tokens.progressTrack,
              thumbColor: tokens.cardBackground,
              overlayColor: tokens.quranAccent.withValues(alpha: 0.12),
              trackHeight: 5,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 9,
                elevation: 1,
              ),
            ),
            child: Slider(
              key: const Key('audio-player-seek'),
              value: value,
              max: max <= 0 ? 1 : max,
              semanticFormatterCallback: (v) =>
                  '${l10n.quranPlayerSeek}: '
                  '${quranClock(context, Duration(milliseconds: v.round()))}',
              onChanged: canSeek ? (v) => setState(() => _drag = v) : null,
              onChangeEnd: canSeek
                  ? (v) {
                      setState(() => _drag = null);
                      unawaited(
                        widget.controller.seek(
                          Duration(milliseconds: v.round()),
                        ),
                      );
                    }
                  : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                Text(
                  quranClock(context, Duration(milliseconds: value.round())),
                  style: small,
                ),
                const Spacer(),
                Text(
                  total == null ? '–:––' : quranClock(context, total),
                  style: small,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.controller, required this.state});

  final QuranAudioController controller;
  final QuranAudioState state;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final playing = quranAudioPlaying(state);
    final busy =
        state.status == QuranAudioStatus.loading ||
        state.status == QuranAudioStatus.buffering;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            key: const Key('audio-player-previous'),
            tooltip: l10n.quranPlayerPrevious,
            iconSize: 40,
            color: tokens.textPrimary,
            disabledColor: tokens.textMuted,
            onPressed: controller.hasPrevious
                ? () => unawaited(controller.previous())
                : null,
            icon: const Icon(Icons.skip_previous_rounded),
          ),
          const SizedBox(width: AppSpacing.lg),
          Tooltip(
            message: playing ? l10n.quranListenPause : l10n.quranListenPlay,
            child: Material(
              key: const Key('audio-player-play'),
              color: tokens.quranAccent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => unawaited(controller.playPause()),
                child: SizedBox.square(
                  dimension: 76,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (busy)
                        SizedBox.square(
                          dimension: 70,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: tokens.quranOnAccent,
                          ),
                        ),
                      Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 44,
                        color: tokens.quranOnAccent,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          IconButton(
            key: const Key('audio-player-next'),
            tooltip: l10n.quranPlayerNext,
            iconSize: 40,
            color: tokens.textPrimary,
            disabledColor: tokens.textMuted,
            onPressed: controller.hasNext
                ? () => unawaited(controller.next())
                : null,
            icon: const Icon(Icons.skip_next_rounded),
          ),
        ],
      ),
    );
  }
}

/// রিপিট · গতি · টাইমার · আয়াত.
class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.state,
    required this.onRepeat,
    required this.onSpeed,
    required this.onTimer,
    required this.onAyahs,
  });

  final QuranAudioState state;
  final VoidCallback onRepeat;
  final VoidCallback onSpeed;
  final VoidCallback onTimer;
  final VoidCallback onAyahs;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final o = state.options;
    final repeating =
        o.ayahForever || o.rangeForever || o.ayahPlays > 1 || o.rangePlays > 1;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.borderColor),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _ToolButton(
              key: const Key('audio-tool-repeat'),
              icon: Icon(
                Icons.repeat_rounded,
                color: repeating ? tokens.quranInk : tokens.textSecondary,
              ),
              label: l10n.quranPlayerRepeat,
              active: repeating,
              onTap: onRepeat,
            ),
            VerticalDivider(width: 1, color: tokens.borderColor),
            _ToolButton(
              key: const Key('audio-tool-speed'),
              icon: Text(
                quranSpeedText(context, o.speed),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: o.speed != 1 ? tokens.quranInk : tokens.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              label: l10n.quranPlayerSpeed,
              active: o.speed != 1,
              onTap: onSpeed,
            ),
            VerticalDivider(width: 1, color: tokens.borderColor),
            _ToolButton(
              key: const Key('audio-tool-timer'),
              icon: Icon(
                Icons.bedtime_outlined,
                color: state.sleep != null
                    ? tokens.quranInk
                    : tokens.textSecondary,
              ),
              label: _TimerLabel(state: state),
              active: state.sleep != null,
              onTap: onTimer,
            ),
            VerticalDivider(width: 1, color: tokens.borderColor),
            _ToolButton(
              key: const Key('audio-tool-ayahs'),
              icon: Icon(
                Icons.format_list_bulleted_rounded,
                color: tokens.textSecondary,
              ),
              label: l10n.quranPlayerAyahs,
              active: false,
              onTap: onAyahs,
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    super.key,
  });

  final Widget icon;

  /// Its words, or a widget that writes them (the timer's time left).
  final Object label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.sm,
                horizontal: 2,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: 28, child: Center(child: icon)),
                  const SizedBox(height: 2),
                  DefaultTextStyle.merge(
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: active ? tokens.textPrimary : tokens.textSecondary,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                    child: switch (label) {
                      final Widget w => w,
                      _ => Text('$label'),
                    },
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

/// "টাইমার", "রেঞ্জ শেষে", or the time left, redrawn once a second while a
/// timed sleep timer runs (paused playback sends no ticks).
class _TimerLabel extends StatefulWidget {
  const _TimerLabel({required this.state});

  final QuranAudioState state;

  @override
  State<_TimerLabel> createState() => _TimerLabelState();
}

class _TimerLabelState extends State<_TimerLabel> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _TimerLabel old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final needs = widget.state.sleepEndsAt != null;
    if (needs && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!needs) {
      _tick?.cancel();
      _tick = null;
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = widget.state;
    final ends = s.sleepEndsAt;
    if (s.sleep?.endOfRange == true) return Text(l10n.quranPlayerEndOfRange);
    if (ends == null) return Text(l10n.quranPlayerTimer);
    final left = ends.difference(DateTime.now());
    return Text(
      quranClock(context, left.isNegative ? Duration.zero : left),
      key: const Key('audio-tool-timer-left'),
    );
  }
}
