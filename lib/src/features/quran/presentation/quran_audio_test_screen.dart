import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../data/quran_audio_library.dart';
import '../data/quran_audio_player.dart';
import '../data/quran_audio_probe.dart';
import '../data/quran_audio_service.dart';
import '../data/quran_repository.dart';
import '../domain/quran_audio.dart';
import '../domain/quran_audio_playback.dart';
import '../domain/quran_models.dart';
import 'quran_audio_playback_ui.dart';
import 'quran_audio_storage_ui.dart';
import 'quran_l10n.dart';
import 'widgets/quran_surah_picker.dart';

/// Test page for recitation audio (docs/notes/quran-audio-phase0.md and
/// quran-audio-phase1.md): pick a surah, first and last ayah, reciter and
/// quality, play the range, and check the sources on this phone. Playback
/// is the app's one shared player: it goes on after this page closes, and
/// the media notification opens this page again. Not the final audio UI.
///
/// Its words are kept here, in both languages, until the real player's
/// screens come (Phase 1 moves them into the ARB files).
Future<void> openQuranAudioTest(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => const QuranAudioTestScreen()));

class QuranAudioTestScreen extends ConsumerStatefulWidget {
  const QuranAudioTestScreen({super.key, this.prober});

  final Future<QuranAudioProbeResult> Function(QuranAudioPlan plan)? prober;

  /// How many copies of this page are open (the notification opens one
  /// only when none is).
  static int openCount = 0;

  @override
  ConsumerState<QuranAudioTestScreen> createState() =>
      _QuranAudioTestScreenState();
}

/// Ready-made test ranges from the Phase 0 request.
const _presets = <({String bn, String en, QuranRef from, QuranRef to})>[
  (
    bn: 'বাকারা ৩০–৪০',
    en: 'Baqarah 30–40',
    from: QuranRef(2, 30),
    to: QuranRef(2, 40),
  ),
  (
    bn: 'বাকারা ১৫০–১৫৫',
    en: 'Baqarah 150–155',
    from: QuranRef(2, 150),
    to: QuranRef(2, 155),
  ),
  (
    bn: 'বাকারা ২৫৫',
    en: 'Baqarah 255',
    from: QuranRef(2, 255),
    to: QuranRef(2, 255),
  ),
  (
    bn: 'ফাতিহা ১–৭',
    en: 'Fatihah 1–7',
    from: QuranRef(1, 1),
    to: QuranRef(1, 7),
  ),
  (bn: 'তাওবা ১–৫', en: 'Tawbah 1–5', from: QuranRef(9, 1), to: QuranRef(9, 5)),
  (
    bn: 'ইখলাস ১–৪',
    en: 'Ikhlas 1–4',
    from: QuranRef(112, 1),
    to: QuranRef(112, 4),
  ),
  (
    bn: 'বাকারা ২৮৬ (শেষ)',
    en: 'Baqarah 286 (last)',
    from: QuranRef(2, 286),
    to: QuranRef(2, 286),
  ),
  (
    bn: 'বাকারা ১ (বিসমিল্লাহ)',
    en: 'Baqarah 1 (bismillah)',
    from: QuranRef(2, 1),
    to: QuranRef(2, 3),
  ),
  (
    bn: 'ভুল রেঞ্জ ৪০–৩০',
    en: 'Wrong range 40–30',
    from: QuranRef(2, 40),
    to: QuranRef(2, 30),
  ),
];

class _QuranAudioTestScreenState extends ConsumerState<QuranAudioTestScreen> {
  late final QuranAudioHost _host = ref.read(quranAudioHostProvider);

  /// The app's shared player; null until the first play.
  late QuranAudioController? _player = _host.current;
  QuranAudioSession? _last;
  final _from = TextEditingController(text: '30');
  final _to = TextEditingController(text: '40');
  int _surah = 2;

  /// Whether a surah started at ayah 1 begins with the bismillah.
  bool _bismillah = true;
  String _reciter = quranReciterAlafasy.id;
  QuranAudioQuality _quality = QuranAudioQuality.kbps64;
  QuranAudioProbeResult? _probe;
  String? _probeProgress;

  /// Repeats, pause and speed (Phase 4); given to the player at play.
  late QuranPlaybackOptions _options =
      _player?.value.options ?? const QuranPlaybackOptions();

  @override
  void initState() {
    super.initState();
    QuranAudioTestScreen.openCount++;
    // Show the range that is playing, or offer the last session. Nothing
    // starts by itself.
    final plan = _player?.value.plan;
    if (plan?.range case final r?) {
      _surah = r.start.surah;
      _from.text = '${r.start.ayah}';
      _to.text = '${r.end.ayah}';
      _reciter = plan!.reciterId;
      _quality = plan.quality;
      _bismillah = plan.withBismillah;
    } else {
      unawaited(
        _host.store.load().then((s) {
          if (mounted && s != null) setState(() => _last = s);
        }),
      );
    }
  }

  @override
  void dispose() {
    // Playback goes on (shared player, media notification).
    QuranAudioTestScreen.openCount--;
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  String _t(String bn, String en) => context.isBangla ? bn : en;

  QuranAudioPlan _plan(QuranData data) => planQuranAudio(
    data: data,
    start: QuranRef(_surah, int.tryParse(_from.text.trim()) ?? 0),
    end: QuranRef(_surah, int.tryParse(_to.text.trim()) ?? 0),
    reciterId: _reciter,
    quality: _quality,
    withBismillah: _bismillah,
  );

  void _setRange(QuranRef from, QuranRef to) => setState(() {
    _surah = from.surah;
    _from.text = '${from.ayah}';
    _to.text = '${to.ayah}';
    _probe = null;
  });

  QuranAudioLabels get _labels => QuranAudioLabels(bangla: context.isBangla);

  Future<QuranAudioController> _obtain() async {
    final nav = Navigator.of(context, rootNavigator: true);
    final player = await _host.obtain(_labels);
    _host.onNotificationTap = () {
      if (QuranAudioTestScreen.openCount == 0 && nav.mounted) {
        unawaited(
          nav.push(
            MaterialPageRoute<void>(
              builder: (_) => const QuranAudioTestScreen(),
            ),
          ),
        );
      }
    };
    if (mounted && _player != player) setState(() => _player = player);
    return player;
  }

  /// Files on the phone for the range that is playing (download / cache).
  QuranAudioResolved? _resolved;

  /// Puts the phone's own files first (download > cache > stream). If the
  /// file store can't be opened, the range streams as before.
  Future<QuranAudioPlan> _local(QuranAudioPlan plan) async {
    try {
      final lib = await ref.read(quranAudioLibraryProvider.future);
      final resolved = await lib.resolve(plan);
      if (mounted) setState(() => _resolved = resolved);
      return resolved.plan;
    } on Object {
      if (mounted) setState(() => _resolved = null);
      return plan;
    }
  }

  Future<void> _play(QuranAudioPlan plan) async {
    final player = await _obtain();
    await player.setOptions(_options);
    await player.start(await _local(plan));
  }

  Future<void> _resume(QuranData data, QuranAudioSession last) async {
    final plan = planQuranAudio(
      data: data,
      start: last.start,
      end: last.end,
      reciterId: last.reciterId,
      quality: last.quality,
      withBismillah: _bismillah,
    );
    if (!plan.isValid) return;
    setState(() {
      _surah = last.start.surah;
      _from.text = '${last.start.ayah}';
      _to.text = '${last.end.ayah}';
      _reciter = last.reciterId;
      _quality = last.quality;
      _last = null;
    });
    final at = last.resumePoint(plan);
    final player = await _obtain();
    await player.setOptions(_options);
    await player.start(
      await _local(plan),
      fromClip: at.clip,
      position: at.position,
    );
  }

  Future<void> _pickSurah() async {
    final s = await showQuranSurahPicker(context, selected: _surah);
    if (s == null || s == quranAllSurahsPick || !mounted) return;
    setState(() {
      _surah = s;
      _from.text = '1';
      _to.text = '1';
      _probe = null;
    });
  }

  Future<void> _check(QuranAudioPlan plan) async {
    setState(() => _probeProgress = '0/${plan.clips.length}');
    final result =
        await (widget.prober?.call(plan) ??
            probeQuranAudio(
              plan,
              onProgress: (done, total) {
                if (mounted) setState(() => _probeProgress = '$done/$total');
              },
            ));
    if (!mounted) return;
    setState(() {
      _probe = result;
      _probeProgress = null;
    });
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_t('কপি হয়েছে', 'Copied'))));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dataAsync = ref.watch(quranDataProvider);
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(_t('তিলাওয়াত (পরীক্ষা)', 'Recitation (test)')),
      ),
      body: dataAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (data) => switch (_player) {
          final player? => ValueListenableBuilder<QuranAudioState>(
            valueListenable: player,
            builder: (context, state, _) => _body(context, data, state),
          ),
          null => _body(context, data, const QuranAudioState()),
        },
      ),
    );
  }

  Widget _body(BuildContext context, QuranData data, QuranAudioState state) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final plan = _plan(data);
    final label = theme.textTheme.titleSmall?.copyWith(
      color: tokens.textSecondary,
      fontWeight: FontWeight.w600,
    );
    final body = theme.textTheme.bodyMedium?.copyWith(
      color: tokens.textPrimary,
    );

    return ListView(
      padding: EdgeInsets.all(tokens.pagePadding),
      children: [
        Text(
          _t(
            'পরীক্ষার পাতা: রেঞ্জ বেছে বাজান, আর "উৎস যাচাই" চেপে এই ফোন থেকে ফাইলের আকার আর সময় মাপুন। '
                'শোনা কোথাও গোনা হয় না।',
            'Test page: pick a range and play it, and tap "Check sources" to '
                'measure file sizes and lengths from this phone. Listening is '
                'not counted anywhere.',
          ),
          style: theme.textTheme.bodySmall?.copyWith(
            color: tokens.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(_t('দ্রুত বাছাই', 'Quick picks'), style: label),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final p in _presets)
              ActionChip(
                label: Text(_t(p.bn, p.en)),
                onPressed: () => _setRange(p.from, p.to),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(_t('রেঞ্জ', 'Range'), style: label),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          key: const Key('audio-surah'),
          onPressed: _pickSurah,
          child: Text(
            '${context.qn(_surah)}. ${context.surahName(_surah)} '
            '(${context.qn(data.surah(_surah).ayahCount)})',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('audio-from'),
                controller: _from,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _t('প্রথম আয়াত', 'First ayah'),
                ),
                onChanged: (_) => setState(() => _probe = null),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: TextField(
                key: const Key('audio-to'),
                controller: _to,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _t('শেষ আয়াত', 'Last ayah'),
                ),
                onChanged: (_) => setState(() => _probe = null),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(_t('কারি', 'Reciter'), style: label),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final r in quranAudioReciters)
              ChoiceChip(
                label: Text(context.isBangla ? r.nameBn : r.nameEn),
                selected: _reciter == r.id,
                onSelected: (_) => setState(() {
                  _reciter = r.id;
                  _probe = null;
                }),
              ),
            for (final q in QuranAudioQuality.values)
              ChoiceChip(
                label: Text('${context.qn(q.kbps)} kbps'),
                selected: _quality == q,
                onSelected: (_) => setState(() {
                  _quality = q;
                  _probe = null;
                }),
              ),
          ],
        ),
        SwitchListTile(
          key: const Key('audio-bismillah'),
          contentPadding: EdgeInsets.zero,
          title: Text(
            _t('সূরার শুরুতে বিসমিল্লাহ', 'Bismillah at the start of a surah'),
          ),
          subtitle: Text(
            _t(
              'আয়াত ১ থেকে শুরু হলে আগে একবার (ফাতিহা আর তাওবায় নয়)। পরের বার চালালে কাজ করবে।',
              'Once before ayah 1 (not for Al-Fatihah or At-Tawbah). Applies the next time you play.',
            ),
          ),
          value: _bismillah,
          onChanged: (v) => setState(() {
            _bismillah = v;
            _probe = null;
          }),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_last case final last? when state.plan == null) ...[
          _ResumeCard(
            session: last,
            t: _t,
            onResume: () => _resume(data, last),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        _PlanSummary(plan: plan, t: _t),
        const SizedBox(height: AppSpacing.lg),
        _PlayerPanel(
          state: state,
          plan: plan,
          t: _t,
          onStart: plan.isValid ? () => _play(plan) : null,
          player: _player,
        ),
        if (_resolved case final r? when state.plan != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _t(
              'ফোনে আছে ${context.qn(r.onPhone)}/${context.qn(r.total)} '
                  '(নামানো ${context.qn(r.downloaded)}, cache ${context.qn(r.cached)}); বাকিগুলো নেট থেকে।',
              'On the phone: ${r.onPhone}/${r.total} '
                  '(downloaded ${r.downloaded}, cache ${r.cached}); the rest streams.',
            ),
            key: const Key('audio-local-count'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        QuranPlaybackPanel(
          state: state,
          options: _options,
          canSleep: _player != null && state.plan != null,
          onOptions: (o) {
            setState(() => _options = o);
            unawaited(_player?.setOptions(o));
          },
          onSleep: (t) => _player?.setSleepTimer(t),
        ),
        const SizedBox(height: AppSpacing.lg),
        QuranAudioDownloadPanel(
          data: data,
          reciterId: _reciter,
          quality: _quality,
          plan: plan,
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('audio-check'),
                onPressed: plan.isValid && _probeProgress == null
                    ? () => _check(plan)
                    : null,
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(
                  _probeProgress == null
                      ? _t('উৎস যাচাই', 'Check sources')
                      : _t(
                          'যাচাই চলছে ${context.qn(_probeProgress!)}',
                          'Checking $_probeProgress',
                        ),
                ),
              ),
            ),
          ],
        ),
        if (_probe case final probe?) ...[
          const SizedBox(height: AppSpacing.md),
          _ProbeSummary(result: probe, t: _t, onCopy: _copy),
        ],
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(child: Text(_t('লগ', 'Log'), style: label)),
            TextButton(
              onPressed: state.log.isEmpty
                  ? null
                  : () => _copy(
                      state.log
                          .map((e) => '${_clock(e.at)} ${e.message}')
                          .join('\n'),
                    ),
              child: Text(_t('লগ কপি', 'Copy log')),
            ),
          ],
        ),
        for (final e in state.log.reversed.take(40))
          Text(
            '${_clock(e.at)}  ${e.message}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              fontFamily: 'monospace',
            ),
          ),
        if (state.log.isEmpty)
          Text('–', style: body?.copyWith(color: tokens.textMuted)),
      ],
    );
  }

  static String _clock(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = ((d.inMilliseconds % 60000) / 1000)
        .toStringAsFixed(1)
        .padLeft(4, '0');
    return '$m:$s';
  }
}

typedef _Tr = String Function(String bn, String en);

class _PlanSummary extends StatelessWidget {
  const _PlanSummary({required this.plan, required this.t});

  final QuranAudioPlan plan;
  final _Tr t;

  String _note(BuildContext context, QuranAudioNote n) {
    final s = context.surahName(n.surah);
    return switch (n.kind) {
      QuranAudioNoteKind.fatihaBismillahIsAyah1 => t(
        'ফাতিহা: বিসমিল্লাহ নিজেই আয়াত ১, আলাদা কিছু যোগ হয়নি।',
        'Fatihah: the bismillah is ayah 1 itself; nothing added.',
      ),
      QuranAudioNoteKind.tawbahNoBismillah => t(
        'তাওবা: বিসমিল্লাহ নেই, তাই কিছু যোগ হয়নি।',
        'Tawbah has no bismillah; nothing added.',
      ),
      QuranAudioNoteKind.bismillahFileAdded => t(
        '$s: আয়াত ১-এর আগে এই কারির বিসমিল্লাহ (ফাতিহার ১ নম্বরের ফাইল) আলাদা করে একবার বাজবে; এটা আয়াত ১ নয়।',
        '$s: this reciter\'s bismillah (his Al-Fatihah 1:1 file) plays once before ayah 1; it is not ayah 1.',
      ),
      QuranAudioNoteKind.bismillahOff => t(
        '$s: বিসমিল্লাহ বন্ধ; আয়াত ১ থেকে সরাসরি শুরু।',
        '$s: bismillah off; starts straight at ayah 1.',
      ),
      QuranAudioNoteKind.bismillahNotInFallback => t(
        '$s: বিকল্প উৎসে আলাদা বিসমিল্লাহ নেই; মূল উৎস না পেলে থেমে জানাবে।',
        '$s: the fallback source has no bismillah file; if the main one '
            'fails, playback stops and says so.',
      ),
      QuranAudioNoteKind.bismillahUnverified => t(
        '$s: এই রেকর্ডিংয়ে বিসমিল্লাহ কোথায় আছে এখনো যাচাই হয়নি; কিছু যোগ করা হয়নি। কানে শুনে দেখুন আয়াত ১-এ আছে কি না।',
        '$s: where this recording has the bismillah is not checked yet; '
            'nothing added. Listen whether ayah 1 has it.',
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    if (!plan.isValid) {
      final why = switch (plan.error!) {
        QuranAudioPlanError.invalidAyah => t(
          'এই আয়াত এই সূরায় নেই।',
          'That ayah is not in this surah.',
        ),
        QuranAudioPlanError.startAfterEnd => t(
          'প্রথম আয়াত শেষ আয়াতের পরে। কিছু বাজবে না।',
          'The first ayah comes after the last. Nothing will play.',
        ),
        QuranAudioPlanError.noSource => t(
          'এই কারির এই মানের ফাইল কোনো উৎসে নেই।',
          'No source has this reciter at this quality.',
        ),
        QuranAudioPlanError.empty => t('বাজানোর কিছু নেই।', 'Nothing to play.'),
      };
      return Text(
        why,
        key: const Key('audio-plan-error'),
        style: theme.textTheme.bodyMedium?.copyWith(color: tokens.dangerColor),
      );
    }
    final ayahs = plan.clips.where((c) => !c.isBismillah).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${context.rangeLabel(plan.range!)}: '
          '${t('${context.qn(ayahs)}টা আয়াত', '$ayahs ayahs')}'
          '${plan.clips.length > ayahs ? t(' + বিসমিল্লাহ', ' + bismillah') : ''}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tokens.textPrimary,
          ),
        ),
        for (final n in plan.notes)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              _note(context, n),
              style: theme.textTheme.bodySmall?.copyWith(
                color: n.kind == QuranAudioNoteKind.bismillahUnverified
                    ? tokens.warningColor
                    : tokens.textSecondary,
                height: 1.4,
              ),
            ),
          ),
      ],
    );
  }
}

class _PlayerPanel extends StatelessWidget {
  const _PlayerPanel({
    required this.state,
    required this.plan,
    required this.t,
    required this.onStart,
    required this.player,
  });

  final QuranAudioState state;
  final QuranAudioPlan plan;
  final _Tr t;
  final VoidCallback? onStart;
  final QuranAudioController? player;

  String _status() => switch (state.status) {
    QuranAudioStatus.idle => t('থেমে আছে', 'Stopped'),
    QuranAudioStatus.loading => t('লোড হচ্ছে…', 'Loading…'),
    QuranAudioStatus.playing => t('বাজছে', 'Playing'),
    QuranAudioStatus.paused => t('বিরতি', 'Paused'),
    QuranAudioStatus.buffering => t('নেট থেকে আনছে…', 'Buffering…'),
    QuranAudioStatus.ended => t('রেঞ্জ শেষ', 'Range finished'),
    QuranAudioStatus.error => t('বাজানো যায়নি', 'Could not play'),
  };

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final active = state.plan != null && state.status != QuranAudioStatus.idle;
    final clip = active ? state.clip : null;
    final dur = state.duration ?? Duration.zero;
    final progress = dur.inMilliseconds == 0
        ? 0.0
        : (state.position.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0);
    final playing =
        state.status == QuranAudioStatus.playing ||
        state.status == QuranAudioStatus.buffering;
    final now = clip == null
        ? t('কিছু বাজছে না', 'Nothing playing')
        : clip.isBismillah
        ? t(
            'বিসমিল্লাহ (${context.surahName(clip.ref.surah)})',
            'Bismillah (${context.surahName(clip.ref.surah)})',
          )
        : context.surahAyahLabel(clip.ref);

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
            Text(
              now,
              key: const Key('audio-now'),
              style: theme.textTheme.titleMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              [
                _status(),
                if (active)
                  switch (state.plan!.ayahNumberAt(state.index)) {
                    final n? => t(
                      'আয়াত ${context.qn(n)}/${context.qn(state.plan!.ayahCount)}',
                      'ayah $n/${state.plan!.ayahCount}',
                    ),
                    null => t('বিসমিল্লাহ', 'Bismillah'),
                  },
                if (active && state.sourceId != null) state.sourceId!,
              ].join(' · '),
              key: const Key('audio-status'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: state.status == QuranAudioStatus.error
                    ? tokens.dangerColor
                    : tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            LinearProgressIndicator(
              value: active ? progress : 0,
              color: tokens.progressFill,
              backgroundColor: tokens.progressTrack,
            ),
            const SizedBox(height: 2),
            Text(
              active
                  ? '${context.qn(_mmss(state.position))} / ${context.qn(_mmss(dur))}'
                  : '',
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textMuted,
              ),
            ),
            if (state.status == QuranAudioStatus.paused &&
                state.pauseReason != QuranPauseReason.none) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                state.pauseReason == QuranPauseReason.sleepTimer
                    ? t(
                        'স্লিপ টাইমারে থেমেছে। চালাতে ▶ চাপুন।',
                        'Stopped by the sleep timer. Press ▶ to go on.',
                      )
                    : state.pauseReason == QuranPauseReason.noisy
                    ? t(
                        'হেডফোন বা ব্লুটুথ খুলে যাওয়ায় থেমেছে। চালাতে ▶ চাপুন।',
                        'Paused because headphones or Bluetooth disconnected. Press ▶ to go on.',
                      )
                    : t(
                        'কল, অ্যালার্ম বা অন্য অ্যাপের শব্দে থেমেছে। নিজে থেকে আবার চলবে না; চালাতে ▶ চাপুন।',
                        'Paused for a call, an alarm or another app. It does not start again by itself; press ▶ to go on.',
                      ),
                key: const Key('audio-paused-reason'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.warningColor,
                  height: 1.4,
                ),
              ),
            ],
            if (state.status == QuranAudioStatus.error) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                t(
                  '${state.plan!.clips[state.errorIndex!]} কোনো উৎস থেকে আনা যায়নি (নেট বা ফাইল)। নিজে থেকে বাদ দেওয়া হবে না।',
                  '${state.plan!.clips[state.errorIndex!]} could not be loaded from any source (network or file). It is never skipped by itself.',
                ),
                key: const Key('audio-error'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.dangerColor,
                  height: 1.4,
                ),
              ),
              if (state.errorMessage != null)
                Text(
                  state.errorMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.textMuted,
                  ),
                ),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  TextButton(
                    key: const Key('audio-retry'),
                    onPressed: player?.retry,
                    child: Text(t('আবার চেষ্টা', 'Retry')),
                  ),
                  TextButton(
                    key: const Key('audio-skip'),
                    onPressed: player?.skipFailed,
                    child: Text(t('এটা বাদ দিয়ে চালান', 'Skip it and go on')),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  key: const Key('audio-prev'),
                  tooltip: t('আগের আয়াত', 'Previous ayah'),
                  onPressed: active ? player?.previous : null,
                  icon: const Icon(Icons.skip_previous_rounded),
                ),
                IconButton.filled(
                  key: const Key('audio-play'),
                  tooltip: playing ? t('বিরতি', 'Pause') : t('চালান', 'Play'),
                  onPressed: active ? player?.playPause : onStart,
                  icon: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                ),
                IconButton(
                  key: const Key('audio-next'),
                  tooltip: t('পরের আয়াত', 'Next ayah'),
                  onPressed: active ? player?.next : null,
                  icon: const Icon(Icons.skip_next_rounded),
                ),
                IconButton(
                  key: const Key('audio-stop'),
                  tooltip: t('থামান', 'Stop'),
                  onPressed: active ? player?.stop : null,
                  icon: const Icon(Icons.stop_rounded),
                ),
              ],
            ),
            if (active && !_same(state.plan, plan) && onStart != null)
              TextButton(
                onPressed: onStart,
                child: Text(t('নতুন রেঞ্জ চালান', 'Play the new range')),
              ),
          ],
        ),
      ),
    );
  }

  static bool _same(QuranAudioPlan? a, QuranAudioPlan b) =>
      a != null &&
      a.range == b.range &&
      a.reciterId == b.reciterId &&
      a.quality == b.quality &&
      a.withBismillah == b.withBismillah;

  static String _mmss(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}

class _ProbeSummary extends StatelessWidget {
  const _ProbeSummary({
    required this.result,
    required this.t,
    required this.onCopy,
  });

  final QuranAudioProbeResult result;
  final _Tr t;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: tokens.textPrimary,
      height: 1.5,
    );
    final ids = result.sourceIds.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final s in ids)
          Text(
            '$s: ${context.qn(result.of(s).length - result.failures(s))}/'
            '${context.qn(result.of(s).length)} ${t('ঠিক আছে', 'ok')}, '
            '${context.qn((result.totalBytes(s) / 1024).toStringAsFixed(0))} KB, '
            '${context.qn(_len(result.totalDuration(s)))}',
            style: result.failures(s) > 0
                ? style?.copyWith(color: tokens.dangerColor)
                : style,
          ),
        if (ids.length > 1)
          Builder(
            builder: (context) {
              final m = result.sameSize(ids[0], ids[1]);
              return Text(
                t(
                  'দুই উৎসে একই আকারের ফাইল: ${context.qn(m.same)}/${context.qn(m.compared)}',
                  'Same file size on both sources: ${m.same}/${m.compared}',
                ),
                style: style,
              );
            },
          ),
        TextButton(
          onPressed: () => onCopy(result.report()),
          child: Text(t('পুরো রিপোর্ট কপি', 'Copy full report')),
        ),
      ],
    );
  }

  static String _len(Duration d) {
    final m = d.inMinutes;
    final s = (d.inMilliseconds % 60000) / 1000;
    return '$m:${s.toStringAsFixed(1).padLeft(4, '0')}';
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({
    required this.session,
    required this.t,
    required this.onResume,
  });

  final QuranAudioSession session;
  final _Tr t;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final range = QuranRange(session.start, session.end);
    final where = session.isBismillah
        ? t('বিসমিল্লাহ', 'Bismillah')
        : context.refLabel(session.ref);
    final p = session.position;
    final at =
        '${p.inMinutes}:${(p.inSeconds % 60).toString().padLeft(2, '0')}';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Padding(
        padding: EdgeInsets.all(tokens.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t('শেষবার যা শুনছিলেন', 'Last listened'),
              style: theme.textTheme.titleSmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${context.rangeLabel(range)} · '
              '${QuranAudioLabels(bangla: context.isBangla).reciter(session.reciterId)} · '
              '${context.qn(session.quality.kbps)} kbps',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.textPrimary,
              ),
            ),
            Text(
              session.finished
                  ? t('পুরো রেঞ্জ শোনা হয়েছিল', 'The whole range was played')
                  : t(
                      '$where-এ থেমেছিল (${context.qn(at)})',
                      'Stopped at $where ($at)',
                    ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            FilledButton.icon(
              key: const Key('audio-resume'),
              onPressed: onResume,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                session.finished
                    ? t('আবার শুরু থেকে শুনুন', 'Play it again')
                    : t(
                        'যেখানে থেমেছিল সেখান থেকে চালান',
                        'Resume where it stopped',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
