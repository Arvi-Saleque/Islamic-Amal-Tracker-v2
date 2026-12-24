import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'quran_lock_snapshot.dart';

/// J0, variant B: the lock-screen reader drawn by Flutter, in its own small
/// Flutter engine (Android `QuranLockFlutterActivity`). It runs nothing of
/// the app: no database, no account, no plugins; only this widget and the
/// snapshot Android hands it. Compared with the native reader for start-up
/// time on slow phones (docs/notes/quran-journey-j0.md).
/// Started from `quranLockMain` in main.dart (the entrypoint must live in
/// the main library to survive tree shaking).
void runQuranLockApp() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QuranLockFlutterApp());
}

const _ui = MethodChannel('iam/quran_lock_ui');

class QuranLockFlutterApp extends StatefulWidget {
  const QuranLockFlutterApp({super.key, this.channel = _ui});

  final MethodChannel channel;

  @override
  State<QuranLockFlutterApp> createState() => _QuranLockFlutterAppState();
}

class _QuranLockFlutterAppState extends State<QuranLockFlutterApp>
    with WidgetsBindingObserver {
  QuranLockSnapshot? _snapshot;
  bool _loaded = false;
  int _index = 0;

  /// Active reading time of this opening (paused with the screen off).
  final Stopwatch _active = Stopwatch();
  bool _running = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  Future<void> _load() async {
    String? raw;
    try {
      raw = await widget.channel.invokeMethod<String>('getSnapshot');
    } on Object {
      raw = null;
    }
    final snap = QuranLockSnapshot.decode(raw);
    if (!mounted) return;
    setState(() {
      _snapshot = snap;
      _index = snap?.startIndex ?? 0;
      _loaded = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_send('firstFrame', const {}));
    });
  }

  Future<void> _send(String method, Map<String, Object?> args) async {
    try {
      await widget.channel.invokeMethod<Object?>(method, args);
    } on Object {
      // The activity is closing.
    }
  }

  Future<void> _record(Map<String, Object?> event) =>
      _send('record', {'json': jsonEncode(event)});

  void _start() {
    if (_running) return;
    _running = true;
    _active.start();
    _tick ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    setState(() {});
  }

  void _pause() {
    if (!_running) return;
    _running = false;
    _active.stop();
    _flushTime();
    setState(() {});
  }

  int _flushed = 0;

  void _flushTime() {
    final seconds = _active.elapsed.inSeconds - _flushed;
    if (seconds <= 0) return;
    _flushed += seconds;
    final ayah = _snapshot?.ayahs[_index];
    unawaited(
      _record({
        'kind': 'readSeconds',
        'seconds': seconds,
        'variant': 'flutter',
        if (ayah != null) 's': ayah.ref.surah,
        if (ayah != null) 'a': ayah.ref.ayah,
      }),
    );
  }

  void _go(int step) {
    final snap = _snapshot;
    if (snap == null) return;
    final next = (_index + step).clamp(0, snap.ayahs.length - 1);
    if (next == _index) return;
    setState(() => _index = next);
    final ayah = snap.ayahs[next];
    unawaited(
      _record({
        'kind': 'position',
        's': ayah.ref.surah,
        'a': ayah.ref.ayah,
        'variant': 'flutter',
      }),
    );
  }

  Future<void> _close() async {
    _pause();
    await _send('close', const {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Screen off or another window on top: reading time stops.
    if (state != AppLifecycleState.resumed) _pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snap = _snapshot;
    final p = snap?.palette;
    // Colours come only from the snapshot (the app's theme); before it
    // loads, or without one, Material's own defaults.
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: (p?.dark ?? true) ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: p == null ? null : Color(p.background),
        fontFamily: 'HindSiliguri',
      ),
      home: Scaffold(
        body: SafeArea(
          child: !_loaded
              ? const SizedBox.shrink()
              : snap == null || p == null
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Open the app once, then try again.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : _body(
                  snap,
                  Color(p.text),
                  Color(p.muted),
                  Color(p.accent),
                  Color(p.onAccent),
                  Color(p.border),
                ),
        ),
      ),
    );
  }

  Widget _body(
    QuranLockSnapshot snap,
    Color text,
    Color muted,
    Color accent,
    Color onAccent,
    Color border,
  ) {
    final ayah = snap.ayahs[_index];
    final labels = snap.labels;
    final done = snap.doneSecondsToday + _active.elapsed.inSeconds;
    final left = snap.targetSeconds - done;
    final reached = snap.targetSeconds > 0 && left <= 0;
    final minutes = left <= 0 ? 0 : (left / 60).ceil();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      labels.title,
                      style: TextStyle(color: muted, fontSize: 14),
                    ),
                    Text(
                      ayah.surahLabel,
                      style: TextStyle(
                        color: text,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                // This opening's own time while reading, so "start" shows
                // at once (J0 test 2), then what is left of the target.
                '${_running || _active.elapsed > Duration.zero ? '${labels.clock(_active.elapsed.inSeconds)} · ' : ''}'
                '${reached ? '✓' : labels.minutesLeft.replaceAll('{m}', labels.number(minutes))}',
                style: TextStyle(color: accent, fontSize: 14),
              ),
              IconButton(
                tooltip: labels.close,
                onPressed: _close,
                icon: Icon(Icons.close_rounded, color: muted),
              ),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            onVerticalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v < -200) _go(1);
              if (v > 200) _go(-1);
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                children: [
                  Text(
                    ayah.arabic,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: text,
                      fontFamily: snap.fontFamily,
                      fontSize: snap.arabicSize,
                      height: 1.9,
                    ),
                  ),
                  if (ayah.translation != null) ...[
                    const SizedBox(height: 20),
                    Text(
                      ayah.translation!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: muted,
                        fontSize: snap.translationSize,
                        height: 1.55,
                      ),
                    ),
                  ],
                  if (reached) ...[
                    const SizedBox(height: 20),
                    Text(
                      labels.targetReached,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: accent, fontSize: 15),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: border)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Row(
            children: [
              IconButton(
                tooltip: labels.previous,
                onPressed: _index > 0 ? () => _go(-1) : null,
                icon: Icon(Icons.chevron_left_rounded, color: text),
              ),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: onAccent,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: _running ? _pause : _start,
                  child: Text(
                    _running
                        ? labels.pause
                        : (_active.elapsed > Duration.zero
                              ? labels.resume
                              : labels.start),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: text,
                  side: BorderSide(color: border),
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () => unawaited(
                  _send('listen', {'s': ayah.ref.surah, 'a': ayah.ref.ayah}),
                ),
                child: Text(labels.listen),
              ),
              IconButton(
                tooltip: labels.next,
                onPressed: _index < snap.ayahs.length - 1 ? () => _go(1) : null,
                icon: Icon(Icons.chevron_right_rounded, color: text),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
