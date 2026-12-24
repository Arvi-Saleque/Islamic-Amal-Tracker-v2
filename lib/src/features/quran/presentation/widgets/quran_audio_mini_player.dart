import '../quran_audio_recovery.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/quran_audio_player.dart';
import '../../data/quran_audio_service.dart';
import '../../data/quran_playlist_player.dart';
import '../quran_audio_player_screen.dart';
import '../quran_audio_ui_common.dart';
import '../quran_l10n.dart';
import 'quran_audio_equalizer.dart';
import 'quran_look.dart';
import 'quran_playlist_player_parts.dart';

/// The mini player's own height (audio UI Scene 12), without the gap.
double quranMiniPlayerHeight(BuildContext context) =>
    66 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.35);

const _gap = AppSpacing.sm;

/// Whether the mini player should show: a range is loaded and not
/// stopped, no full player is open, and the keyboard is down. Rebuilds
/// [builder] only when that changes, never on position ticks.
class QuranMiniPlayerPresence extends ConsumerStatefulWidget {
  const QuranMiniPlayerPresence({required this.builder, super.key});

  final Widget Function(BuildContext context, bool visible) builder;

  @override
  ConsumerState<QuranMiniPlayerPresence> createState() =>
      _QuranMiniPlayerPresenceState();
}

class _QuranMiniPlayerPresenceState
    extends ConsumerState<QuranMiniPlayerPresence> {
  late final QuranAudioHost _host = ref.read(quranAudioHostProvider);
  QuranAudioController? _controller;
  bool _active = false;

  @override
  void initState() {
    super.initState();
    _host.controllerListenable.addListener(_attach);
    QuranAudioUi.fullPlayerOpen.addListener(_changed);
    _attach();
  }

  @override
  void dispose() {
    _host.controllerListenable.removeListener(_attach);
    QuranAudioUi.fullPlayerOpen.removeListener(_changed);
    _controller?.removeListener(_check);
    super.dispose();
  }

  void _attach() {
    final c = _host.controllerListenable.value ?? _host.current;
    if (c == _controller) return;
    _controller?.removeListener(_check);
    _controller = c;
    c?.addListener(_check);
    _check();
  }

  void _check() {
    final c = _controller;
    final active = c != null && quranAudioActive(c.value);
    if (active != _active) {
      _active = active;
      _rebuild();
    }
  }

  void _changed() => _rebuild();

  /// The full player opening or closing can tell us while a frame is
  /// being built; the change then shows on the next frame.
  void _rebuild() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final visible =
        _active && QuranAudioUi.fullPlayerOpen.value == 0 && !keyboard;
    return widget.builder(context, visible);
  }
}

/// The app's pages with the mini player above the floating bottom bar.
/// While it shows, the pages end that much higher (their own bottom
/// padding and floating buttons move up with them), so it covers nothing.
class QuranMiniPlayerScaffold extends StatelessWidget {
  const QuranMiniPlayerScaffold({
    required this.body,
    required this.bottomBar,
    super.key,
  });

  final Widget body;
  final Widget bottomBar;

  @override
  Widget build(BuildContext context) => QuranAudioRecoveryWatcher(
    child: QuranMiniPlayerPresence(
      builder: (context, visible) {
        final lift = visible ? quranMiniPlayerHeight(context) + _gap : 0.0;
        return Scaffold(
          extendBody: true,
          body: Padding(
            padding: EdgeInsets.only(bottom: lift),
            child: body,
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (visible)
                const Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    _gap,
                  ),
                  child: QuranAudioMiniPlayer(),
                ),
              bottomBar,
            ],
          ),
        );
      },
    ),
  );
}

/// The mini player on its own, for a full-screen page that has no bottom
/// bar (the Quran reader in each of its modes). Takes no room while
/// nothing plays. [safeBottom]: off where the page already keeps clear of
/// the phone's bottom edge below it.
class QuranMiniPlayerSlot extends StatelessWidget {
  const QuranMiniPlayerSlot({this.safeBottom = true, super.key});

  final bool safeBottom;

  @override
  Widget build(BuildContext context) => QuranMiniPlayerPresence(
    builder: (context, visible) => visible
        ? SafeArea(
            top: false,
            bottom: safeBottom,
            child: const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                _gap,
                AppSpacing.md,
                _gap,
              ),
              child: QuranAudioMiniPlayer(),
            ),
          )
        : const SizedBox.shrink(),
  );
}

/// "আল-বাকারা · আয়াত ৩২ / মিশারি আল-আফাসি" with ▶/⏸, ⏭ and ✕, and the
/// ayah's progress. A tap on the words opens the full player.
class QuranAudioMiniPlayer extends ConsumerWidget {
  const QuranAudioMiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final host = ref.watch(quranAudioHostProvider);
    final controller = host.controllerListenable.value ?? host.current;
    if (controller == null) return const SizedBox.shrink();
    return ValueListenableBuilder<QuranAudioState>(
      valueListenable: controller,
      builder: (context, state, _) {
        if (!quranAudioActive(state)) return const SizedBox.shrink();
        return _MiniBar(controller: controller, state: state, host: host);
      },
    );
  }
}

class _MiniBar extends StatelessWidget {
  const _MiniBar({
    required this.controller,
    required this.state,
    required this.host,
  });

  final QuranAudioController controller;
  final QuranAudioState state;
  final QuranAudioHost host;

  void _open(BuildContext context) {
    quranAudioOpenPlayerOnNotificationTap(
      host,
      Navigator.of(context, rootNavigator: true),
    );
    unawaited(openQuranAudioPlayer(context));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final plan = state.plan!;
    final clip = state.clip ?? plan.clips.first;
    final playing = quranAudioPlaying(state);
    final d = state.duration;
    final progress = d == null || d.inMilliseconds == 0 || state.inGap
        ? 0.0
        : (state.position.inMilliseconds / d.inMilliseconds).clamp(0.0, 1.0);
    final title =
        '${context.surahName(clip.ref.surah)} · ${quranClipLabel(context, clip)}';
    final radius = BorderRadius.circular(20);
    return SizedBox(
      key: const Key('quran-mini-player'),
      height: quranMiniPlayerHeight(context),
      child: Material(
        color: tokens.quranSoft,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: tokens.quranAccent.withValues(alpha: 0.45)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      key: const Key('quran-mini-open'),
                      onTap: () => _open(context),
                      child: Semantics(
                        button: true,
                        hint: l10n.quranMiniOpen,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: AppSpacing.md,
                          ),
                          child: Row(
                            children: [
                              QuranAudioEqualizer(
                                color: tokens.quranInk,
                                playing: playing,
                                size: 22,
                              ),
                              Container(
                                width: 1,
                                height: 30,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                ),
                                color: tokens.borderColor,
                              ),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            color: tokens.textPrimary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    Text(
                                      plan.queue == null
                                          ? quranReciterName(
                                              context,
                                              plan.reciterId,
                                            )
                                          : _queueLine(context, state),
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
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Tooltip(
                    message: playing
                        ? l10n.quranListenPause
                        : l10n.quranListenPlay,
                    child: Material(
                      key: const Key('quran-mini-play'),
                      color: tokens.quranAccent,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => unawaited(controller.playPause()),
                        child: SizedBox.square(
                          dimension: 44,
                          child: Icon(
                            playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: tokens.quranOnAccent,
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('quran-mini-next'),
                    tooltip: l10n.quranPlayerNext,
                    color: tokens.textPrimary,
                    disabledColor: tokens.textMuted,
                    onPressed: controller.hasNext
                        ? () => unawaited(controller.next())
                        : null,
                    icon: const Icon(Icons.skip_next_rounded),
                  ),
                  IconButton(
                    key: const Key('quran-mini-close'),
                    tooltip: l10n.quranMiniClose,
                    color: tokens.textSecondary,
                    onPressed: () => unawaited(controller.stop()),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              color: tokens.quranAccent,
              backgroundColor: tokens.progressTrack,
            ),
          ],
        ),
      ),
    );
  }
}

/// "ঘুমানোর আগে · অংশ ২/৭" for a playlist (or a collection or bookmarks
/// in order).
String _queueLine(BuildContext context, QuranAudioState state) {
  final queue = state.plan!.queue!;
  final p = quranPlaylistProgress(state);
  final l10n = AppLocalizations.of(context);
  final title = quranQueueTitle(context, queue);
  if (p == null) return title;
  return '$title · ${l10n.quranPlayerPlaylistItem(context.qn(p.entryIndex + 1), context.qn(p.entryCount))}';
}
