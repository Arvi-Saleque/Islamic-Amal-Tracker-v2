import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../quran/data/quran_repository.dart';
import '../../quran/domain/quran_models.dart';
import '../application/journey_controller.dart';
import '../domain/journey_engine.dart';
import '../domain/journey_models.dart';
import 'quran_journey_lab_screen.dart' show quranJourneyParseRef;

/// J1 on the developer page: make a journey, run sessions, see what is
/// counted. English only (developer tools).
class JourneyEngineLabSection extends ConsumerStatefulWidget {
  const JourneyEngineLabSection({super.key});

  @override
  ConsumerState<JourneyEngineLabSection> createState() =>
      _JourneyEngineLabSectionState();
}

class _JourneyEngineLabSectionState
    extends ConsumerState<JourneyEngineLabSection> {
  Timer? _tick;
  JourneyScope _scope = JourneyScope.wholeQuran;
  final _number = TextEditingController(text: '67');
  final _range = TextEditingController(text: '2:255');
  int _minutes = journeyDefaultMinutes;
  JourneyMode _mode = JourneyMode.listenAlong;

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(journeyControllerProvider.notifier).load());
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && ref.read(journeyControllerProvider).live != null) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _number.dispose();
    _range.dispose();
    super.dispose();
  }

  String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final view = ref.watch(journeyControllerProvider);
    final ctl = ref.read(journeyControllerProvider.notifier);
    final data = ref.watch(quranDataProvider).value;
    final j = view.journey;
    final live = view.live;
    final now = DateTime.now();

    Widget button(String label, Future<Object?> Function() onTap) =>
        OutlinedButton(onPressed: () => unawaited(onTap()), child: Text(label));

    final lines = <String>[
      if (!view.loaded) 'loading…',
      if (view.newerData) 'saved journey is from a newer app (read only)',
      if (j == null && view.loaded) 'no journey',
      if (j != null) ...[
        '${j.config.scope.name} ${j.config.range} · ${j.config.dailyMinutes} min · ${j.config.mode.name} · ${j.config.status.name}',
        'position ${j.position} · last confirmed ${j.lastConfirmed ?? '-'}',
        if (data != null)
          'covered ${journeyCoveredInRange(data, j)}/${journeyRangeLength(data, j.config.range)} ayahs',
        'today ${_clock(journeyDayOf(j, journeyDayKey(now)).activeSeconds)} of ${_clock(journeyDayOf(j, journeyDayKey(now)).goalSeconds)}'
            ' · left ${_clock(journeySecondsLeftToday(j, now, liveSeconds: live == null ? 0 : ctl.liveSeconds()))}',
        'total ${_clock(j.totalSeconds)} (read ${_clock(j.secondsOf(JourneyMode.read))}, listen ${_clock(j.secondsOf(JourneyMode.listen))}, along ${_clock(j.secondsOf(JourneyMode.listenAlong))}, mushaf ${_clock(j.secondsOf(null))})',
        'days done ${journeyCompletedDays(j).length} · missed ${journeyMissedDays(j, now).length} · skipped ${journeySkippedDays(j, now).length}',
      ],
      if (live != null)
        'session ${live.running ? 'running' : 'paused'} ${_clock(ctl.liveSeconds())} · at ${live.position} · confirmed to ${live.confirmedTo ?? '-'}'
            '${live.oneAyah ? ' · one ayah' : ''}${ctl.targetReached() ? ' · TARGET REACHED' : ''}${live.extended ? ' · extended' : ''}',
      if (view.interrupted != null)
        'interrupted session: ${_clock(view.interrupted!.seconds)} at ${view.interrupted!.position}',
      if (view.lastStep != null)
        'last step: ${[if (view.lastStep!.newSurah) 'new surah', if (view.lastStep!.newJuz) 'new juz', if (view.lastStep!.atSurahEnd) 'surah end', if (view.lastStep!.atRangeEnd) 'journey end', if (view.lastStep!.atQuranEnd) 'Quran end', if (!view.lastStep!.moved) 'did not move'].join(', ')}',
      if (view.message != null) '→ ${view.message}',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'J1 · journey engine',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        for (final l in lines)
          Text(l, style: TextStyle(color: tokens.textPrimary, fontSize: 13)),
        const SizedBox(height: 12),
        if (j == null) ...[
          Wrap(
            spacing: 8,
            children: [
              for (final s in JourneyScope.values)
                ChoiceChip(
                  label: Text(s.name),
                  selected: _scope == s,
                  onSelected: (_) => setState(() => _scope = s),
                ),
            ],
          ),
          if (_scope == JourneyScope.surah || _scope == JourneyScope.juz)
            TextField(
              controller: _number,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'surah / juz number',
              ),
            ),
          if (_scope == JourneyScope.custom)
            TextField(
              controller: _range,
              decoration: const InputDecoration(
                labelText: 'range start-end (2:255-2:286)',
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              for (final m in [...journeyPresetMinutes, 15, 30])
                ChoiceChip(
                  label: Text('$m min'),
                  selected: _minutes == m,
                  onSelected: (_) => setState(() => _minutes = m),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final m in JourneyMode.values)
                ChoiceChip(
                  label: Text(m.name),
                  selected: _mode == m,
                  onSelected: (_) => setState(() => _mode = m),
                ),
            ],
          ),
          const SizedBox(height: 8),
          button('Create journey', () async {
            QuranRange? custom;
            if (_scope == JourneyScope.custom) {
              final parts = _range.text.split('-');
              final a = quranJourneyParseRef(parts.first);
              final b = parts.length > 1 ? quranJourneyParseRef(parts[1]) : a;
              if (a != null && b != null) custom = QuranRange(a, b);
            }
            return ctl.createJourney(
              scope: _scope,
              number: int.tryParse(_number.text.trim()),
              custom: custom,
              minutes: _minutes,
              mode: _mode,
            );
          }),
        ] else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (view.interrupted != null) ...[
                button('Recover (count it)', ctl.recoverInterrupted),
                button('Continue it', ctl.continueInterrupted),
              ],
              if (live == null && view.interrupted == null) ...[
                button('Start', () => ctl.start()),
                button('One ayah', () => ctl.start(oneAyah: true)),
              ],
              if (live != null) ...[
                if (live.running)
                  button('Pause', ctl.pause)
                else
                  button('Resume', ctl.resume),
                button('‹ Previous', ctl.previous),
                button('Next ›', ctl.next),
                button('Confirm this ayah', () => ctl.confirmTo(live.position)),
                button('Extend', ctl.extend),
                button('Finish', () => ctl.finish()),
                button(
                  'Finish (ayah done)',
                  () => ctl.finish(confirmCurrent: true),
                ),
                button('Continue tomorrow', () => ctl.finish()),
                button('Abandon', ctl.abandon),
              ],
              button('Mushaf 5 min', () => ctl.addMushafSession(minutes: 5)),
              button('Mushaf 5 min + next 3 ayahs', () async {
                if (data == null) return null;
                final from = j.position;
                final to = data.refAt(
                  (data.indexOf(from) + 2).clamp(
                    0,
                    data.indexOf(j.config.range.end),
                  ),
                );
                return ctl.addMushafSession(
                  minutes: 5,
                  range: QuranRange(from, to),
                  confirmRange: true,
                );
              }),
              if (j.config.status == JourneyStatus.paused)
                button('Resume journey', () => ctl.setPaused(false))
              else if (!j.isCompleted)
                button('Pause journey', () => ctl.setPaused(true)),
              for (final m in journeyPresetMinutes)
                button('$m min/day', () => ctl.updateSettings(minutes: m)),
              button('Delete journey', ctl.deleteJourney),
            ],
          ),
        const SizedBox(height: 8),
        if (j != null && j.history.isNotEmpty) ...[
          Text(
            'History (newest first)',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          for (final h in j.history.reversed.take(12))
            Text(
              '${TimeOfDay.fromDateTime(h.startedAt).format(context)} ${h.source.name} ${h.mode.name} ${h.outcome.name}'
              ' ${_clock(h.seconds)}${h.from == null ? '' : ' ${h.from}-${h.to}'}${h.credited ? '' : ' (not counted)'}',
              style: TextStyle(color: tokens.textSecondary, fontSize: 12),
            ),
        ],
      ],
    );
  }
}
