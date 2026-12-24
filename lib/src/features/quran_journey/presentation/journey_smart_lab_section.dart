import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../quran/data/quran_repository.dart';
import '../application/journey_controller.dart';
import '../domain/journey_completion.dart';
import '../domain/journey_engine.dart';
import '../domain/journey_pace.dart';

/// Tells the journey when the app goes to the background or comes back
/// (the screen turning off pauses the app too). Wrap any screen a reading
/// session runs on.
class JourneyActivityObserver extends ConsumerStatefulWidget {
  const JourneyActivityObserver({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<JourneyActivityObserver> createState() =>
      _JourneyActivityObserverState();
}

class _JourneyActivityObserverState
    extends ConsumerState<JourneyActivityObserver>
    with WidgetsBindingObserver {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tick = Timer.periodic(const Duration(seconds: 5), (_) {
      ref.read(journeyControllerProvider.notifier).tick();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final front = state == AppLifecycleState.resumed;
    ref
        .read(journeyControllerProvider.notifier)
        .reportActivity(
          (a) => a.copyWith(appInFront: front, screenOn: front || a.screenOn),
        );
  }

  @override
  void dispose() {
    _tick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => ref.read(journeyControllerProvider.notifier).touch(),
    child: widget.child,
  );
}

/// J2 on the developer page: paces, estimates, the active-time state.
class JourneySmartLabSection extends ConsumerStatefulWidget {
  const JourneySmartLabSection({super.key});

  @override
  ConsumerState<JourneySmartLabSection> createState() =>
      _JourneySmartLabSectionState();
}

class _JourneySmartLabSectionState
    extends ConsumerState<JourneySmartLabSection> {
  bool _audio = false;
  bool _buffering = false;
  bool _call = false;

  String _clock(num seconds) {
    final s = seconds.round();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final view = ref.watch(journeyControllerProvider);
    final ctl = ref.read(journeyControllerProvider.notifier);
    final data = ref.watch(quranDataProvider).value;
    final j = view.journey;
    final pace = view.pace;
    final now = DateTime.now();
    final lines = <String>[
      for (final k in JourneyPaceKind.values)
        '${k.name}: ${pace.secondsPerWord(k, reciterId: j?.config.reciterId).toStringAsFixed(2)} s/word'
            ' · ${pace.entryOf(k).samples} sessions · ${pace.confidenceOf(k, reciterId: j?.config.reciterId).name}',
      for (final r in pace.recitationByReciter.entries)
        'reciter ${r.key}: ${r.value.secondsPerWord?.toStringAsFixed(2)} s/word (${r.value.samples} ayahs)',
    ];
    if (j != null && data != null) {
      final kind = journeyPaceKindOf(j.config.mode);
      final left = journeySecondsLeftToday(j, now);
      final e = journeyEstimate(
        data: data,
        range: j.config.range,
        from: j.position,
        targetSeconds: left == 0 ? j.config.dailySeconds : left,
        model: pace,
        kind: kind,
        reciterId: j.config.reciterId,
        translationAt: ref.read(journeyTranslationLookupProvider),
      );
      final a = journeyAnalytics(data: data, journey: j, pace: pace, now: now);
      final r = a.finish.rounded();
      lines.addAll([
        'estimate (${e.confidence.name}): about ${e.ayahs} ayahs (${e.lowAyahs}-${e.highAyahs}), to ${e.end}, ~${_clock(e.seconds)}'
            '${e.reachesRangeEnd ? ' · reaches the end' : ''}',
        'left to the end: ~${_clock(a.secondsLeftEstimate)} · about ${r.amount} ${r.unit} (${journeyDayKey(a.finish.date)})',
        'covered ${(a.coveredFraction * 100).toStringAsFixed(1)}% · surahs done ${a.completedSurahs.length} · juz done ${a.completedJuz.length}'
            ' · avg/day ${_clock(a.averageDailySeconds)}'
            '${a.ayahsPerMinute == null ? '' : ' · ${a.ayahsPerMinute!.toStringAsFixed(1)} ayahs/min'}',
      ]);
    }
    final live = view.live;
    if (live != null) {
      lines.add(
        'counting: ${live.running ? 'on' : 'paused'} · tags ${live.tags.isEmpty ? '-' : live.tags.join(', ')}'
        '${view.askingStillReading ? ' · ASKING "still reading?"' : ''}',
      );
      final action = journeyAtAyahEnd(
        mode: live.mode,
        targetReached: ctl.targetReached(),
        extended: live.extended,
        alreadyShown: false,
        oneAyah: live.oneAyah,
      );
      lines.add('at this ayah\'s end: ${action.name}');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'J2 · smart reading',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        for (final l in lines)
          Text(l, style: TextStyle(color: tokens.textPrimary, fontSize: 13)),
        if (view.askingStillReading)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: () => ctl.answerStillReading(stillReading: true),
                  child: const Text('Still reading'),
                ),
                OutlinedButton(
                  onPressed: () => ctl.answerStillReading(stillReading: false),
                  child: const Text('I stopped'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'Simulate (J3 reports the real audio):',
          style: TextStyle(color: tokens.textSecondary, fontSize: 12),
        ),
        Wrap(
          spacing: 8,
          children: [
            FilterChip(
              label: const Text('audio playing'),
              selected: _audio,
              onSelected: (v) {
                setState(() => _audio = v);
                ctl.reportActivity((a) => a.copyWith(audioPlaying: v));
              },
            ),
            FilterChip(
              label: const Text('buffering'),
              selected: _buffering,
              onSelected: (v) {
                setState(() => _buffering = v);
                ctl.reportActivity((a) => a.copyWith(audioBuffering: v));
              },
            ),
            FilterChip(
              label: const Text('in a call'),
              selected: _call,
              onSelected: (v) {
                setState(() => _call = v);
                ctl.reportActivity((a) => a.copyWith(inCall: v));
              },
            ),
          ],
        ),
      ],
    );
  }
}
