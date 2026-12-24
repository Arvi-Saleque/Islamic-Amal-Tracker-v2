import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../quran/data/quran_reader_store.dart';
import '../../quran/data/quran_repository.dart';
import '../../quran/data/quran_translation_repository.dart';
import '../../quran/presentation/quran_l10n.dart';
import '../../quran/presentation/quran_reader_screen.dart';
import '../../quran/presentation/widgets/quran_ayah_view.dart';
import '../../quran/presentation/widgets/quran_look.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../application/journey_audio.dart';
import '../application/journey_controller.dart';
import '../domain/journey_active_time.dart';
import '../domain/journey_engine.dart';
import '../domain/journey_models.dart';
import '../domain/journey_stats.dart';
import '../lock/quran_lock_snapshot_builder.dart';
import 'journey_home_card.dart';
import 'journey_smart_lab_section.dart';
import 'journey_texts.dart';

/// Opens today's session (J5, প৩). [mode] overrides the journey's own
/// for this session (the home card's "Listen"); [resume] opens the one
/// already running.
Future<void> openJourneySession(
  BuildContext context, {
  JourneyMode? mode,
  bool resume = false,
}) => Navigator.of(context, rootNavigator: true).push<void>(
  MaterialPageRoute(
    builder: (_) => JourneySessionScreen(mode: mode, resume: resume),
  ),
);

/// One ayah at a time, big, in the reader's own font: swipe up (or "next")
/// for the next one, the minutes ring at the top. Listening modes follow
/// the recitation on the shared player. Ends on a short summary (প৪).
class JourneySessionScreen extends ConsumerStatefulWidget {
  const JourneySessionScreen({this.mode, this.resume = false, super.key});

  final JourneyMode? mode;
  final bool resume;

  @override
  ConsumerState<JourneySessionScreen> createState() =>
      _JourneySessionScreenState();
}

class _JourneySessionScreenState extends ConsumerState<JourneySessionScreen> {
  Timer? _clock;
  bool _starting = true;
  bool _targetShown = false;
  bool _closing = false;
  bool? _meaning;
  int _direction = 1;
  JourneyCommitResult? _result;
  String? _error;

  JourneyController get _ctl => ref.read(journeyControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _result == null) setState(() {});
    });
    unawaited(_begin());
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _begin() async {
    await _ctl.load();
    final view = ref.read(journeyControllerProvider);
    final j = view.journey;
    if (j == null) return _fail();
    if (j.config.status == JourneyStatus.paused) await _ctl.setPaused(false);
    final mode = widget.mode ?? view.live?.mode ?? j.config.mode;
    var live = ref.read(journeyControllerProvider).live;
    if (live == null && !widget.resume) {
      if (journeyIsListening(mode)) {
        if (!mounted) return;
        await _listen(mode);
      } else {
        await _ctl.start(mode: mode);
      }
    } else if (live != null &&
        journeyIsListening(live.mode) &&
        !ref.read(journeyAudioProvider).attached) {
      if (!mounted) return;
      await _listen(live.mode);
    }
    live = ref.read(journeyControllerProvider).live;
    if (!mounted) return;
    if (live == null) return _fail();
    setState(() => _starting = false);
  }

  void _fail() {
    if (!mounted) return;
    setState(() {
      _starting = false;
      _error = ref.read(journeyControllerProvider).message ?? '…';
    });
  }

  Future<void> _listen(JourneyMode mode) async {
    final audio = ref.read(journeyAudioProvider.notifier);
    final bangla = context.isBangla;
    final r = await audio.listen(bangla: bangla, mode: mode);
    if (r == JourneyListenResult.conflict && mounted) {
      final bn = context.isBangla;
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(bn ? 'অন্য কিছু বাজছে' : 'Something else is playing'),
          content: Text(
            bn
                ? 'আজকের জার্নি চালাবেন? যা বাজছিল তার জায়গা প্লেয়ারে রাখা থাকবে।'
                : "Play today's journey? What was playing keeps its place.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(bn ? 'থাক' : 'Keep it'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(bn ? 'জার্নি চালান' : 'Play the journey'),
            ),
          ],
        ),
      );
      if (yes == true) {
        await audio.listen(bangla: bangla, mode: mode, force: true);
      }
    }
  }

  Future<void> _move(int by) async {
    setState(() => _direction = by);
    final step = by > 0 ? await _ctl.next() : await _ctl.previous();
    if (!mounted || step == null) return;
    if (!step.moved && step.atRangeEnd && by > 0) {
      await _stop(confirmCurrent: true);
    }
  }

  Future<void> _stop({required bool confirmCurrent}) async {
    if (_closing) return;
    _closing = true;
    final live = ref.read(journeyControllerProvider).live;
    if (live != null && journeyIsListening(live.mode)) {
      await ref.read(journeyAudioProvider.notifier).stop();
    }
    final result = await _ctl.finish(confirmCurrent: confirmCurrent);
    if (!mounted) return;
    if (result == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _result = result);
    _closing = false;
  }

  Future<void> _twoMore() async {
    final j = ref.read(journeyControllerProvider).journey;
    setState(() {
      _result = null;
      _targetShown = true;
      _starting = true;
    });
    final m = widget.mode ?? j?.config.mode ?? JourneyMode.read;
    if (journeyIsListening(m)) {
      await _listen(m);
    } else {
      await _ctl.start(mode: m);
    }
    await _ctl.extend();
    if (!mounted) return;
    if (ref.read(journeyControllerProvider).live == null) return _fail();
    setState(() => _starting = false);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final t = JourneyTexts.of(context);
    final result = _result;
    return PopScope(
      canPop: result != null || _error != null || _starting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_stop(confirmCurrent: false));
      },
      child: JourneyActivityObserver(
        child: Scaffold(
          backgroundColor: tokens.pageBackground,
          body: SafeArea(
            child: result != null
                ? JourneySessionEnd(
                    result: result,
                    onTwoMore: _twoMore,
                    onDone: () => Navigator.of(context).pop(),
                  )
                : _error != null
                ? _ErrorView(
                    message: _error!,
                    onClose: () => Navigator.of(context).pop(),
                  )
                : _starting
                ? Center(
                    child: CircularProgressIndicator(color: tokens.quranAccent),
                  )
                : _session(t),
          ),
        ),
      ),
    );
  }

  Widget _session(JourneyTexts t) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final view = ref.watch(journeyControllerProvider);
    final audio = ref.watch(journeyAudioProvider);
    final data = ref.watch(quranDataProvider).value;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final shown = ref.watch(quranShownTranslationsProvider);
    final live = view.live;
    final j = view.journey;
    if (live == null || j == null || data == null) {
      return Center(
        child: CircularProgressIndicator(color: tokens.quranAccent),
      );
    }
    final listening = journeyIsListening(live.mode);
    final shownRef = listening
        ? (audio.playingRef ?? live.position)
        : live.position;
    final look = quranReaderTextLook(prefs, app);
    final meaning =
        _meaning ??
        (live.mode == JourneyMode.readTranslation ||
            live.mode == JourneyMode.listenAlong);
    final translation = !meaning || prefs.translationsOff || shown.isEmpty
        ? null
        : quranLockPlainTranslation(shown.first.textAt(data.indexOf(shownRef)));

    final now = DateTime.now();
    final goal = journeyDayOf(j, journeyDayKey(now)).goalSeconds;
    final done = journeyDayOf(j, journeyDayKey(now)).activeSeconds;
    final todayLive = _ctl.liveSeconds();
    final progress = goal <= 0
        ? 0.0
        : ((done + todayLive) / goal).clamp(0.0, 1.0);
    final reached = _ctl.targetReached();
    final showTarget = listening
        ? audio.stoppedAtTarget
        : reached && !live.extended && !_targetShown;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.sm,
            tokens.pagePadding,
            0,
          ),
          child: Row(
            children: [
              IconButton(
                key: const Key('journey-session-close'),
                tooltip: t.closeSession,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => _stop(confirmCurrent: false),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.ref(shownRef.surah, shownRef.ayah),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      t.modeName(live.mode),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              JourneyRing(
                progress: progress,
                complete: reached,
                size: 52,
                child: Text(
                  t.clock(todayLive),
                  key: const Key('journey-session-clock'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tokens.quranInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (view.askingStillReading)
          _Banner(
            key: const Key('journey-still-reading'),
            icon: Icons.visibility_rounded,
            text: t.stillReading,
            primary: t.yes,
            secondary: t.no,
            onPrimary: () => _ctl.answerStillReading(stillReading: true),
            onSecondary: () => _ctl.answerStillReading(stillReading: false),
          )
        else if (showTarget)
          _Banner(
            key: const Key('journey-target-reached'),
            icon: Icons.check_circle_rounded,
            text: t.timeUp,
            primary: t.stopHere,
            secondary: t.keepGoing,
            onPrimary: () => _stop(confirmCurrent: !listening),
            onSecondary: () async {
              setState(() => _targetShown = true);
              if (listening) {
                await ref
                    .read(journeyAudioProvider.notifier)
                    .extendAndContinue();
              } else {
                await _ctl.extend();
              }
            },
          ),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragEnd: listening
                ? null
                : (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v < -250) unawaited(_move(1));
                    if (v > 250) unawaited(_move(-1));
                  },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, anim) => SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(0, 0.12 * _direction),
                  end: Offset.zero,
                ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: SingleChildScrollView(
                key: ValueKey(shownRef),
                padding: EdgeInsets.symmetric(
                  horizontal: tokens.pagePadding,
                  vertical: AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (shownRef.ayah == 1)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.quranSoft,
                              borderRadius: BorderRadius.circular(
                                tokens.pillRadius,
                              ),
                            ),
                            child: Text(
                              context.isBangla
                                  ? 'সূরা ${t.surah(shownRef.surah)}'
                                  : t.surah(shownRef.surah),
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: tokens.quranInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    QuranAyahText(
                      key: const Key('journey-session-ayah'),
                      text: data.text(shownRef),
                      number: shownRef.ayah,
                      look: look,
                      textAlign: TextAlign.center,
                    ),
                    if (translation != null) ...[
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        translation,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: tokens.textSecondary,
                          fontSize:
                              prefs.translationSize ?? app.effective.banglaSize,
                          height: 1.6,
                        ),
                      ),
                    ],
                    if (!listening) ...[
                      const SizedBox(height: AppSpacing.xxl),
                      Center(
                        child: Text(
                          t.swipeUp,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            tokens.pagePadding,
            AppSpacing.md,
            tokens.pagePadding,
            AppSpacing.lg,
          ),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            border: Border(top: BorderSide(color: tokens.borderColor)),
          ),
          child: Row(
            children: [
              IconButton.outlined(
                key: const Key('journey-session-meaning'),
                tooltip: t.meaning,
                isSelected: meaning,
                onPressed: () => setState(() => _meaning = !meaning),
                icon: const Icon(Icons.translate_rounded),
              ),
              const Spacer(),
              if (listening)
                IconButton.filled(
                  key: const Key('journey-session-play'),
                  tooltip: audio.playing ? t.pause : t.play,
                  iconSize: 36,
                  style: IconButton.styleFrom(
                    backgroundColor: tokens.quranAccent,
                    foregroundColor: tokens.quranOnAccent,
                    minimumSize: const Size(64, 64),
                  ),
                  onPressed: () =>
                      ref.read(journeyAudioProvider.notifier).togglePlay(),
                  icon: Icon(
                    audio.playing
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                )
              else ...[
                IconButton.outlined(
                  key: const Key('journey-session-previous'),
                  tooltip: t.previous,
                  onPressed: () => _move(-1),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                ),
                const SizedBox(width: AppSpacing.md),
                FilledButton.icon(
                  key: const Key('journey-session-next'),
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.quranAccent,
                    foregroundColor: tokens.quranOnAccent,
                    minimumSize: const Size(120, 52),
                  ),
                  onPressed: () => _move(1),
                  icon: const Icon(Icons.keyboard_arrow_up_rounded),
                  label: Text(t.nextAyah),
                ),
              ],
              const Spacer(),
              IconButton.outlined(
                key: const Key('journey-session-stop'),
                tooltip: t.stopHere,
                onPressed: () => _stop(confirmCurrent: !listening),
                icon: const Icon(Icons.stop_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.text,
    required this.primary,
    required this.secondary,
    required this.onPrimary,
    required this.onSecondary,
    super.key,
  });

  final IconData icon;
  final String text;
  final String primary;
  final String secondary;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.md,
        tokens.pagePadding,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: tokens.quranSoft,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(color: tokens.quranAccent.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: tokens.quranInk),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    text,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: tokens.quranInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              children: [
                TextButton(onPressed: onSecondary, child: Text(secondary)),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.quranAccent,
                    foregroundColor: tokens.quranOnAccent,
                  ),
                  onPressed: onPrimary,
                  child: Text(primary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onClose});

  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final t = JourneyTexts.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(tokens.pagePadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.info_outline_rounded, color: tokens.textMuted, size: 40),
            const SizedBox(height: AppSpacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(onPressed: onClose, child: Text(t.closeSession)),
          ],
        ),
      ),
    );
  }
}

/// The session's end (প৪): what today came to, the streak, this week,
/// where tomorrow starts.
class JourneySessionEnd extends StatelessWidget {
  const JourneySessionEnd({
    required this.result,
    required this.onTwoMore,
    required this.onDone,
    super.key,
  });

  final JourneyCommitResult result;
  final VoidCallback onTwoMore;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final t = JourneyTexts.of(context);
    final s = result.state;
    final now = DateTime.now();
    final day = journeyDayOf(s, journeyDayKey(now));
    final goalMinutes = (day.goalSeconds / 60).ceil();
    final streak = journeyStreak(s, now);
    final week = journeyRecentDays(s, now, days: 7);
    final pos = s.position;
    return ListView(
      key: const Key('journey-session-end'),
      padding: EdgeInsets.all(tokens.pagePadding),
      children: [
        const SizedBox(height: AppSpacing.xl),
        Center(
          child: JourneyRing(
            progress: day.goalSeconds <= 0
                ? 0
                : day.activeSeconds / day.goalSeconds,
            complete: day.completed,
            size: 120,
            child: Icon(
              day.completed ? Icons.check_rounded : Icons.menu_book_rounded,
              size: 52,
              color: day.completed ? tokens.successColor : tokens.quranInk,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          t.alhamdulillah,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          day.completed
              ? t.sessionDone(goalMinutes)
              : t.sessionPartial(t.clock(day.activeSeconds)),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            color: tokens.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: _Stat(
                icon: Icons.format_list_numbered_rounded,
                value: t.ayahCount(result.newlyConfirmed),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _Stat(
                icon: Icons.local_fire_department_rounded,
                value: t.streakDays(streak),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        JourneyWeekStrip(days: week),
        const SizedBox(height: AppSpacing.lg),
        Text(
          s.isCompleted
              ? t.completedJourney
              : t.tomorrowFrom(pos.surah, pos.ayah),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(color: tokens.quranInk),
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          key: const Key('journey-end-done'),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.quranAccent,
            foregroundColor: tokens.quranOnAccent,
            minimumSize: const Size.fromHeight(52),
          ),
          onPressed: onDone,
          child: Text(t.done),
        ),
        if (!s.isCompleted) ...[
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            key: const Key('journey-end-more'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: onTwoMore,
            child: Text(t.twoMore),
          ),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: tokens.quranInk),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Seven (or thirty) small squares: done, some, break, nothing.
class JourneyWeekStrip extends StatelessWidget {
  const JourneyWeekStrip({required this.days, this.columns = 7, super.key});

  final List<({String dayKey, JourneyDayLook look})> days;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return LayoutBuilder(
      builder: (context, c) {
        const gap = 6.0;
        final size = ((c.maxWidth - gap * (columns - 1)) / columns).clamp(
          10.0,
          44.0,
        );
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final d in days)
              Semantics(
                label: '${d.dayKey} ${d.look.name}',
                child: Container(
                  width: size,
                  height: columns == 7 ? size * 0.8 : size,
                  decoration: BoxDecoration(
                    color: switch (d.look) {
                      JourneyDayLook.done => tokens.quranAccent,
                      JourneyDayLook.partial => tokens.quranAccent.withValues(
                        alpha: 0.4,
                      ),
                      JourneyDayLook.paused => tokens.cardBackgroundSoft,
                      JourneyDayLook.empty => tokens.progressTrack,
                    },
                    borderRadius: BorderRadius.circular(6),
                    border: d.look == JourneyDayLook.paused
                        ? Border.all(color: tokens.borderColor)
                        : null,
                  ),
                  child: d.look == JourneyDayLook.done && columns == 7
                      ? Icon(
                          Icons.check_rounded,
                          size: size * 0.5,
                          color: tokens.quranOnAccent,
                        )
                      : null,
                ),
              ),
          ],
        );
      },
    );
  }
}
