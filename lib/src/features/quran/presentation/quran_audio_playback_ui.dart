import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../data/quran_audio_player.dart';
import '../domain/quran_audio_playback.dart';
import 'quran_l10n.dart';

/// Phase 4 (docs/notes/quran-audio-phase4.md): repeat, pause, speed and
/// sleep-timer controls for the audio test page, with what the player is
/// doing now. Not the final audio UI; words stay here in both languages.
class QuranPlaybackPanel extends StatefulWidget {
  const QuranPlaybackPanel({
    super.key,
    required this.state,
    required this.options,
    required this.canSleep,
    required this.onOptions,
    required this.onSleep,
  });

  final QuranAudioState state;
  final QuranPlaybackOptions options;

  /// The sleep timer needs a range that is playing or loaded.
  final bool canSleep;
  final ValueChanged<QuranPlaybackOptions> onOptions;
  final ValueChanged<QuranSleepTimer?> onSleep;

  @override
  State<QuranPlaybackPanel> createState() => _QuranPlaybackPanelState();
}

class _QuranPlaybackPanelState extends State<QuranPlaybackPanel> {
  bool _finishAyah = true;
  Timer? _tick;

  @override
  void didUpdateWidget(covariant QuranPlaybackPanel old) {
    super.didUpdateWidget(old);
    _syncTick();
  }

  @override
  void initState() {
    super.initState();
    _syncTick();
  }

  /// Redraws the time left once a second while a timer runs.
  void _syncTick() {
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

  String _t(String bn, String en) => context.isBangla ? bn : en;

  String _plays(int n) => n == 0 ? '∞' : context.qn(n);

  String _secs(Duration d) {
    final s = (d.inMilliseconds / 1000).toStringAsFixed(1);
    return context.isBangla ? context.qn(s) : s;
  }

  String _clock(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return context.qn('$m:$s');
  }

  Future<void> _custom() async {
    final controller = TextEditingController(text: '20');
    final minutes = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(_t('কত মিনিট পর থামবে?', 'Stop after how many minutes?')),
        content: TextField(
          key: const Key('audio-sleep-custom-field'),
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(_t('না', 'Cancel')),
          ),
          TextButton(
            key: const Key('audio-sleep-custom-ok'),
            onPressed: () =>
                Navigator.pop(c, int.tryParse(controller.text.trim())),
            child: Text(_t('ঠিক আছে', 'OK')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (minutes == null || minutes <= 0 || minutes > 24 * 60) return;
    widget.onSleep(
      QuranSleepTimer.after(
        Duration(minutes: minutes),
        finishAyah: _finishAyah,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final o = widget.options;
    final st = widget.state;
    final label = theme.textTheme.bodySmall?.copyWith(
      color: tokens.textSecondary,
      fontWeight: FontWeight.w600,
    );

    Widget chips<T>(
      String keyPrefix,
      List<T> values,
      T selected,
      String Function(T) text,
      ValueChanged<T> onPick,
    ) => Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final v in values)
          ChoiceChip(
            key: Key('$keyPrefix-$v'),
            label: Text(text(v)),
            selected: v == selected,
            onSelected: (_) => onPick(v),
          ),
      ],
    );

    final gapText = {
      QuranGapMode.off: _t('বন্ধ', 'Off'),
      QuranGapMode.s2: _t('২ সে', '2s'),
      QuranGapMode.s3: _t('৩ সে', '3s'),
      QuranGapMode.s5: _t('৫ সে', '5s'),
      QuranGapMode.s10: _t('১০ সে', '10s'),
      QuranGapMode.adaptive: _t('আয়াতের সমান', 'Same as ayah'),
    };

    // What the player is doing now.
    final active = st.plan != null && st.status != QuranAudioStatus.idle;
    final lines = <String>[
      if (active && st.clip?.isBismillah == true)
        _t(
          'বিসমিল্লাহ (একবার, রিপিট হয় না) · রেঞ্জ ${context.qn(st.rangeCycle)}/${_plays(st.options.rangePlays)}',
          'Bismillah (once, not repeated) · range ${st.rangeCycle}/${_plays(st.options.rangePlays)}',
        )
      else if (active)
        _t(
          'রিপিট ${context.qn(st.ayahPlay)}/${_plays(st.options.ayahPlays)} · '
              'রেঞ্জ ${context.qn(st.rangeCycle)}/${_plays(st.options.rangePlays)}',
          'Repeat ${st.ayahPlay}/${_plays(st.options.ayahPlays)} · '
              'range ${st.rangeCycle}/${_plays(st.options.rangePlays)}',
        ),
      if (st.inGap)
        _t(
          'বিরতি: আর ${_secs(st.gapLeft ?? Duration.zero)} সে',
          'Pause: ${_secs(st.gapLeft ?? Duration.zero)}s left',
        ),
      _t('গতি ${context.qn(st.options.speed)}x', 'Speed ${st.options.speed}x'),
      if (st.sleep case final sleep?)
        sleep.endOfRange
            ? _t('স্লিপ টাইমার: রেঞ্জ শেষে', 'Sleep timer: end of range')
            : st.sleepFinishing
            ? _t(
                'স্লিপ টাইমার: এই আয়াত শেষ হলে থামবে',
                'Sleep timer: stops after this ayah',
              )
            : _t(
                'স্লিপ টাইমার: আর ${_clock(_left(st))}${sleep.finishAyah ? ' (আয়াত শেষ করে)' : ''}',
                'Sleep timer: ${_clock(_left(st))} left${sleep.finishAyah ? ' (finishes the ayah)' : ''}',
              ),
    ];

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
              _t('শোনার নিয়ম', 'Playback'),
              style: theme.textTheme.titleSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final l in lines)
              Text(
                l,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            Text(_t('প্রতি আয়াত কতবার', 'Each ayah'), style: label),
            chips(
              'audio-ayah-plays',
              quranRepeatChoices,
              o.ayahPlays,
              _plays,
              (v) => widget.onOptions(o.copyWith(ayahPlays: v)),
            ),
            if (o.ayahForever)
              Text(
                _t(
                  'পরের আয়াতে যেতে ⏭ চাপুন।',
                  'Press ⏭ to go to the next ayah.',
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textMuted,
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            Text(_t('পুরো রেঞ্জ কতবার', 'Whole range'), style: label),
            chips(
              'audio-range-plays',
              quranRepeatChoices,
              o.rangePlays,
              _plays,
              (v) => widget.onOptions(o.copyWith(rangePlays: v)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(_t('তিলাওয়াতের মাঝে বিরতি', 'Pause between'), style: label),
            chips(
              'audio-gap',
              QuranGapMode.values,
              o.gap,
              (g) => gapText[g]!,
              (v) => widget.onOptions(o.copyWith(gap: v)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(_t('গতি', 'Speed'), style: label),
            chips(
              'audio-speed',
              quranSpeedChoices,
              o.speed,
              (v) => '${context.qn(v)}x',
              (v) => widget.onOptions(o.copyWith(speed: v)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(_t('স্লিপ টাইমার', 'Sleep timer'), style: label),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final d in quranSleepChoices)
                  ActionChip(
                    key: Key('audio-sleep-${d.inMinutes}'),
                    label: Text(
                      _t(
                        '${context.qn(d.inMinutes)} মিনিট',
                        '${d.inMinutes} min',
                      ),
                    ),
                    onPressed: widget.canSleep
                        ? () => widget.onSleep(
                            QuranSleepTimer.after(d, finishAyah: _finishAyah),
                          )
                        : null,
                  ),
                ActionChip(
                  key: const Key('audio-sleep-custom'),
                  label: Text(_t('নিজে লিখুন', 'Custom')),
                  onPressed: widget.canSleep ? _custom : null,
                ),
                ActionChip(
                  key: const Key('audio-sleep-end'),
                  label: Text(_t('রেঞ্জ শেষে', 'End of range')),
                  onPressed: widget.canSleep
                      ? () => widget.onSleep(const QuranSleepTimer.endOfRange())
                      : null,
                ),
                if (st.sleep != null)
                  ActionChip(
                    key: const Key('audio-sleep-off'),
                    label: Text(_t('বন্ধ', 'Off')),
                    onPressed: () => widget.onSleep(null),
                  ),
              ],
            ),
            CheckboxListTile(
              key: const Key('audio-sleep-finish'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: _finishAyah,
              onChanged: (v) => setState(() => _finishAyah = v ?? true),
              title: Text(
                _t('চলতি আয়াত শেষ করে থামবে', 'Finish the current ayah first'),
              ),
            ),
            if (!widget.canSleep)
              Text(
                _t(
                  'স্লিপ টাইমার বাজানো শুরুর পরে দেওয়া যায়।',
                  'The sleep timer can be set once playback has started.',
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Duration _left(QuranAudioState st) {
    final end = st.sleepEndsAt;
    if (end == null) return Duration.zero;
    final left = end.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }
}
