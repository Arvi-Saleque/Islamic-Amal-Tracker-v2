import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../data/quran_audio_downloads.dart';
import '../data/quran_audio_library.dart';
import '../data/quran_audio_player.dart';
import '../data/quran_audio_service.dart';
import '../data/quran_playlist_import.dart';
import '../data/quran_playlist_player.dart';
import '../data/quran_playlist_store.dart';
import '../data/quran_repository.dart';
import '../domain/quran_audio.dart';
import '../domain/quran_models.dart';
import '../domain/quran_playlist.dart';
import 'quran_audio_player_screen.dart';
import 'quran_audio_ui_common.dart';
import 'quran_l10n.dart';
import 'quran_listen_screen.dart';
import 'widgets/quran_audio_control_sheets.dart';
import 'widgets/quran_look.dart';

/// Audio UI batch 5 (docs/notes/quran-audio-ui.md): what to do when an
/// ayah can't be played after every source (Scene 19), and the completion
/// page after a range played to its natural end (Scene 20). Both are shown
/// by [QuranAudioRecoveryWatcher], once each, and only while the app is in
/// front: nothing brings the app forward, and what happened while it was
/// in the background shows when the listener comes back.

/// Why an ayah could not be played, as far as the error tells.
enum QuranAudioFailure {
  offline,
  localFile,
  network,
  server,
  missingRecording,
  corrupt,
  unsupported,
  other,
}

/// The sources tried for the failed clip, in order (all of them: the
/// player moves to the next source only after one fails).
List<Uri> quranAudioTriedSources(QuranAudioState s) {
  final plan = s.plan;
  final clip = s.errorIndex;
  if (plan == null || clip == null || clip >= plan.clips.length) return [];
  final c = plan.clips[clip].candidates;
  if (c.isEmpty) return [];
  final last = (clip < s.sourceOf.length ? s.sourceOf[clip] : 0).clamp(
    0,
    c.length - 1,
  );
  return [for (var i = 0; i <= last; i++) c[i].url];
}

/// The cause, from the most reliable facts first: whether the phone is
/// online ([network], from the download manager's connectivity watch),
/// whether a file on the phone that was tried is missing ([missingFiles]),
/// the player's error type (just_audio sends ExoPlayer's type on Android:
/// 0 source, 1 renderer), and only then words in its message.
QuranAudioFailure quranAudioFailureOf(
  QuranAudioState s, {
  QuranNetKind? network,
  bool missingFiles = false,
}) {
  final m = (s.errorMessage ?? '').toLowerCase();
  final tried = quranAudioTriedSources(s);
  final last = tried.isEmpty ? null : tried.last;
  final triedRemote = tried.any((u) => u.scheme != 'file');
  final code = int.tryParse(m.split(':').first.trim());
  bool has(List<String> words) => words.any(m.contains);

  if (network == QuranNetKind.none && triedRemote) {
    return QuranAudioFailure.offline;
  }
  if (has(['failed host lookup', 'network is unreachable', 'no address'])) {
    return QuranAudioFailure.offline;
  }
  if (last?.scheme != 'file' &&
      (has(['response code: 404', 'http 404', ' 404']) ||
          m.startsWith('404'))) {
    return QuranAudioFailure.missingRecording;
  }
  if (RegExp(r'\b5\d\d\b').hasMatch(m) || has(['server error'])) {
    return QuranAudioFailure.server;
  }
  if (code == 1 || has(['unsupported', 'unrecognized', 'codec', 'decoder'])) {
    return last?.scheme == 'file'
        ? QuranAudioFailure.corrupt
        : QuranAudioFailure.unsupported;
  }
  if (has(['corrupt', 'malformed', 'invalid data', 'parser'])) {
    return QuranAudioFailure.corrupt;
  }
  if (missingFiles ||
      has(['no such file', 'enoent', 'filenotfound', 'file not found']) ||
      (!triedRemote && last?.scheme == 'file')) {
    return QuranAudioFailure.localFile;
  }
  if (has(['socket', 'connection', 'timed out', 'timeout', 'reset'])) {
    return QuranAudioFailure.network;
  }
  return QuranAudioFailure.other;
}

/// Whether a file on the phone that was tried for the failed clip is gone.
bool quranAudioMissingFiles(QuranAudioState s) {
  for (final u in quranAudioTriedSources(s)) {
    if (u.scheme != 'file') continue;
    try {
      if (!File(u.toFilePath()).existsSync()) return true;
    } on Object {
      return true;
    }
  }
  return false;
}

String quranAudioFailureText(BuildContext context, QuranAudioFailure f) {
  final l10n = AppLocalizations.of(context);
  return switch (f) {
    QuranAudioFailure.offline => l10n.quranRecoverOffline,
    QuranAudioFailure.localFile => l10n.quranRecoverLocal,
    QuranAudioFailure.network => l10n.quranRecoverNetwork,
    QuranAudioFailure.server => l10n.quranRecoverServer,
    QuranAudioFailure.missingRecording => l10n.quranRecoverMissing,
    QuranAudioFailure.corrupt => l10n.quranRecoverCorrupt,
    QuranAudioFailure.unsupported => l10n.quranRecoverUnsupported,
    QuranAudioFailure.other => l10n.quranRecoverOther,
  };
}

/// The range's ayahs (a bismillah is not one), the ones recited to their
/// end, and those not.
({List<int> ayahs, List<int> heard, List<int> left}) quranAudioHeardOf(
  QuranAudioState s,
) {
  final plan = s.plan;
  if (plan == null) return (ayahs: const [], heard: const [], left: const []);
  final ayahs = [
    for (var i = 0; i < plan.clips.length; i++)
      if (!plan.clips[i].isBismillah) i,
  ];
  return (
    ayahs: ayahs,
    heard: [
      for (final i in ayahs)
        if (s.heard.contains(i)) i,
    ],
    left: [
      for (final i in ayahs)
        if (!s.heard.contains(i)) i,
    ],
  );
}

/// The range that follows [range] with as many ayahs, inside its surah;
/// null at the surah's end or for a range over several surahs.
QuranRange? quranAudioNextRange(QuranData data, QuranRange range) {
  if (!range.isOneSurah) return null;
  final count = data.surah(range.start.surah).ayahCount;
  final from = range.end.ayah + 1;
  if (from > count) return null;
  final length = range.end.ayah - range.start.ayah + 1;
  final to = (from + length - 1).clamp(from, count);
  return QuranRange(
    QuranRef(range.start.surah, from),
    QuranRef(range.start.surah, to),
  );
}

// ---------------------------------------------------------------- Scene 19

/// Shows the recovery sheet for the clip that failed. Closes by itself
/// once the error is gone (a retry from the player, a new session).
Future<void> showQuranAudioRecoverySheet(
  BuildContext context,
  QuranAudioController controller,
) => showQuranAudioSheet<void>(
  context,
  (_) => QuranAudioRecoveryPanel(controller: controller),
);

class QuranAudioRecoveryPanel extends StatefulWidget {
  const QuranAudioRecoveryPanel({required this.controller, super.key});

  final QuranAudioController controller;

  @override
  State<QuranAudioRecoveryPanel> createState() =>
      _QuranAudioRecoveryPanelState();
}

class _QuranAudioRecoveryPanelState extends State<QuranAudioRecoveryPanel> {
  bool _busy = false;
  late final QuranAudioState _shown = widget.controller.value;
  late final bool _missingFiles = quranAudioMissingFiles(_shown);
  QuranNetKind? _network;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    // The download manager watches connectivity; use it when it's there.
    try {
      final lib = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(quranAudioLibraryProvider).value;
      _network = lib?.downloads.network;
    } on Object {
      _network = null;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (widget.controller.value.status != QuranAudioStatus.error &&
        mounted &&
        !_busy) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _act(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    Navigator.of(context).pop();
    await action();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final s = _shown;
    final plan = s.plan;
    final failed = s.errorIndex;
    if (plan == null || failed == null || failed >= plan.clips.length) {
      return const SizedBox.shrink();
    }
    final clip = plan.clips[failed];
    final range = plan.range;
    int? next;
    for (var i = failed + 1; i < plan.clips.length; i++) {
      if (!s.skipped.contains(i)) {
        next = i;
        break;
      }
    }
    final canSkip = widget.controller.canSkipFailed && next != null;
    final danger = tokens.readableOn(tokens.dangerColor, tokens.pageBackground);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuranAudioSheetHead(
          icon: Icons.error_outline_rounded,
          title: l10n.quranRecoverTitle(quranClipLabel(context, clip)),
          subtitle: range == null
              ? null
              : l10n.quranRecoverWhere(
                  context.surahName(clip.ref.surah),
                  range.isOneSurah
                      ? quranAyahsLabel(context, range)
                      : context.rangeLabel(range),
                ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          key: const Key('recover-cause'),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: Color.lerp(tokens.cardBackground, tokens.dangerColor, 0.1),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.wifi_tethering_error_rounded, color: danger),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  quranAudioFailureText(
                    context,
                    quranAudioFailureOf(
                      s,
                      network: _network,
                      missingFiles: _missingFiles,
                    ),
                  ),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: tokens.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.quranRecoverTried,
          style: theme.textTheme.bodySmall?.copyWith(color: tokens.textMuted),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton.icon(
          key: const Key('recover-retry'),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.quranAccent,
            foregroundColor: tokens.quranOnAccent,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
          onPressed: _busy ? null : () => _act(widget.controller.retry),
          icon: const Icon(Icons.refresh_rounded),
          label: Text(l10n.quranRecoverRetry),
        ),
        if (canSkip) ...[
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            key: const Key('recover-skip'),
            style: OutlinedButton.styleFrom(
              foregroundColor: tokens.textPrimary,
              side: BorderSide(color: tokens.borderColor),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
            ),
            onPressed: _busy ? null : () => _act(widget.controller.skipFailed),
            icon: const Icon(Icons.skip_next_rounded),
            label: Text(
              l10n.quranRecoverSkipTo(
                quranClipLabel(context, plan.clips[next]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              l10n.quranRecoverSkipNote,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textMuted,
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          key: const Key('recover-stop'),
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.quranRecoverStop),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Scene 20

/// What the listener picked on the completion page.
sealed class QuranDoneAction {
  const QuranDoneAction();
}

class QuranDoneAgain extends QuranDoneAction {
  const QuranDoneAgain();
}

class QuranDoneNext extends QuranDoneAction {
  const QuranDoneNext(this.range);
  final QuranRange range;
}

class QuranDoneRemaining extends QuranDoneAction {
  const QuranDoneRemaining();
}

class QuranDoneOther extends QuranDoneAction {
  const QuranDoneOther();
}

class QuranAudioCompletionScreen extends ConsumerWidget {
  const QuranAudioCompletionScreen({required this.state, super.key});

  static const routeName = 'quran-audio-completion';

  /// The session as it ended.
  final QuranAudioState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(quranDataProvider).value;
    final plan = state.plan!;
    final range = plan.range!;
    final counts = quranAudioHeardOf(state);
    final partial = counts.left.isNotEmpty;
    final next = data == null ? null : quranAudioNextRange(data, range);

    Widget primary(String label, Key key, QuranDoneAction a, IconData icon) =>
        FilledButton.icon(
          key: key,
          style: FilledButton.styleFrom(
            backgroundColor: tokens.quranAccent,
            foregroundColor: tokens.quranOnAccent,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
          onPressed: () => Navigator.of(context).pop(a),
          icon: Icon(icon),
          label: Text(label, textAlign: TextAlign.center),
        );

    Widget secondary(String label, Key key, QuranDoneAction a, IconData icon) =>
        OutlinedButton.icon(
          key: key,
          style: OutlinedButton.styleFrom(
            foregroundColor: tokens.textPrimary,
            side: BorderSide(color: tokens.borderColor),
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
          onPressed: () => Navigator.of(context).pop(a),
          icon: Icon(icon),
          label: Text(label, textAlign: TextAlign.center),
        );

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                key: const Key('done-close'),
                tooltip: l10n.quranDoneClose,
                onPressed: () => Navigator.of(context).pop(),
                color: tokens.textPrimary,
                icon: const Icon(Icons.close_rounded),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  0,
                  tokens.pagePadding,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _DoneMark(),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      partial
                          ? l10n.quranDonePartialTitle
                          : l10n.quranDoneTitle,
                      key: const Key('done-title'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      range.isOneSurah
                          ? '${context.surahName(range.start.surah)} · '
                                '${quranAyahsLabel(context, range)}'
                          : context.rangeLabel(range),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      quranReciterName(context, plan.reciterId),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Container(
                      key: const Key('done-count'),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: tokens.quranSoft,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                      ),
                      child: Text(
                        partial
                            ? l10n.quranDonePartial(
                                context.qn(counts.heard.length),
                                context.qn(counts.ayahs.length),
                                context.qn(counts.left.length),
                              )
                            : l10n.quranDoneHeard(
                                context.qn(counts.heard.length),
                              ),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.quranInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (partial) ...[
                      primary(
                        l10n.quranDoneRemaining(context.qn(counts.left.length)),
                        const Key('done-remaining'),
                        const QuranDoneRemaining(),
                        Icons.playlist_play_rounded,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    (partial ? secondary : primary)(
                      l10n.quranDoneAgain,
                      const Key('done-again'),
                      const QuranDoneAgain(),
                      Icons.replay_rounded,
                    ),
                    if (next != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      secondary(
                        l10n.quranDoneNext(
                          context.qn(next.end.ayah - next.start.ayah + 1),
                          context.qn(next.start.ayah),
                          context.qn(next.end.ayah),
                        ),
                        const Key('done-next'),
                        QuranDoneNext(next),
                        Icons.skip_next_rounded,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      key: const Key('done-other'),
                      onPressed: () =>
                          Navigator.of(context).pop(const QuranDoneOther()),
                      child: Text(l10n.quranDoneOther),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoneMark extends StatelessWidget {
  const _DoneMark();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Center(
      child: ExcludeSemantics(
        child: Container(
          width: 128,
          height: 128,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.quranSoft,
            border: Border.all(
              color: tokens.quranAccent.withValues(alpha: 0.35),
              width: 6,
            ),
          ),
          child: Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.quranAccent,
              ),
              child: Icon(
                Icons.headphones_rounded,
                size: 38,
                color: tokens.quranOnAccent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- watcher

/// Watches the one shared player and shows Scene 19 when an ayah fails
/// and Scene 20 when a range completes, once each, on the root navigator.
/// While the app is in the background it only remembers; it shows what
/// still holds when the listener comes back.
class QuranAudioRecoveryWatcher extends ConsumerStatefulWidget {
  const QuranAudioRecoveryWatcher({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<QuranAudioRecoveryWatcher> createState() =>
      _QuranAudioRecoveryWatcherState();
}

class _QuranAudioRecoveryWatcherState
    extends ConsumerState<QuranAudioRecoveryWatcher>
    with WidgetsBindingObserver {
  late final QuranAudioHost _host = ref.read(quranAudioHostProvider);
  QuranAudioController? _c;
  QuranAudioStatus? _last;
  bool _errorPending = false;
  bool _sheetOpen = false;
  bool _doneOpen = false;
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _host.controllerListenable.addListener(_attach);
    _attach();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _host.controllerListenable.removeListener(_attach);
    _c?.removeListener(_onState);
    _playlists?.close();
    _account?.close();
    super.dispose();
  }

  void _attach() {
    final c = _host.controllerListenable.value ?? _host.current;
    if (c == _c) return;
    _c?.removeListener(_onState);
    _c = c;
    _last = c?.value.status;
    c?.addListener(_onState);
  }

  void _onState() {
    final s = _c?.value;
    if (s == null) return;
    _watchPlaylist(s);
    if (s.status == QuranAudioStatus.error) {
      if (_last != QuranAudioStatus.error) _errorPending = true;
    } else {
      _errorPending = false;
    }
    _last = s.status;
    _schedule();
  }

  bool get _inFront {
    final l = WidgetsBinding.instance.lifecycleState;
    return l == null || l == AppLifecycleState.resumed;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _schedule();
  }

  void _schedule() {
    if (_scheduled || !mounted) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      _show();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _show() {
    final c = _c;
    if (c == null || !mounted || !_inFront) return;
    final s = c.value;
    if (_errorPending && s.status == QuranAudioStatus.error && !_sheetOpen) {
      _errorPending = false;
      _sheetOpen = true;
      unawaited(
        showQuranAudioRecoverySheet(
          context,
          c,
        ).whenComplete(() => _sheetOpen = false),
      );
      return;
    }
    final done = s.completion;
    if (done != null &&
        done != QuranAudioUi.shownCompletion &&
        s.status == QuranAudioStatus.ended &&
        s.plan?.range != null &&
        !_doneOpen) {
      QuranAudioUi.shownCompletion = done;
      unawaited(_openDone(s));
    }
  }

  Future<void> _openDone(QuranAudioState s) async {
    _doneOpen = true;
    final nav = Navigator.of(context, rootNavigator: true);
    final action = await nav.push<QuranDoneAction>(
      MaterialPageRoute<QuranDoneAction>(
        settings: const RouteSettings(
          name: QuranAudioCompletionScreen.routeName,
        ),
        builder: (_) => QuranAudioCompletionScreen(state: s),
      ),
    );
    _doneOpen = false;
    if (action == null || !mounted) return;
    final data = ref.read(quranDataProvider).value;
    final plan = s.plan!;
    final range = plan.range!;
    QuranAudioPlan planFor(QuranRange r) => planQuranAudio(
      data: data!,
      start: r.start,
      end: r.end,
      reciterId: plan.reciterId,
      quality: plan.quality,
    );
    switch (action) {
      case QuranDoneAgain():
        if (data != null) {
          await startQuranAudioRange(context, ref, planFor(range));
        }
      case QuranDoneNext(:final range):
        if (data != null) {
          await startQuranAudioRange(context, ref, planFor(range));
        }
      case QuranDoneRemaining():
        if (data == null) return;
        final again = planFor(range);
        final skip = <int>{
          for (var i = 0; i < again.clips.length; i++)
            // A bismillah goes with its ayah 1.
            if (again.clips[i].isBismillah
                ? s.heard.contains(i + 1)
                : s.heard.contains(i))
              i,
        };
        var from = 0;
        while (from < again.clips.length && skip.contains(from)) {
          from++;
        }
        if (from >= again.clips.length) return;
        await startQuranAudioRange(
          context,
          ref,
          again,
          fromClip: from,
          skip: skip,
          // Same range, same clips: what was heard stays heard, so the
          // completion after this counts the whole range.
          heard: {
            for (final i in s.heard)
              if (i < again.clips.length) i,
          },
        );
      case QuranDoneOther():
        nav.popUntil(
          (r) => r.settings.name != QuranAudioPlayerScreen.routeName,
        );
        if (QuranListenScreen.openCount == 0) {
          unawaited(
            nav.push(
              MaterialPageRoute<void>(
                builder: (_) => const QuranListenScreen(),
              ),
            ),
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;

  /// Playlist Phases 02-03: while a queue plays (a saved playlist, or a
  /// collection or bookmarks played directly), the saved playlists and
  /// the signed-in account are watched. A deleted saved playlist stops
  /// (a passing copy never does), and any queue stops when another
  /// account signs in or the user signs out. Edits never change what
  /// plays. Nothing is watched while a single range plays.
  ProviderSubscription<AsyncValue<List<QuranPlaylist>>>? _playlists;
  ProviderSubscription<String?>? _account;
  String? _accountAtStart;

  void _watchPlaylist(QuranAudioState s) {
    final playing =
        s.plan?.isPlaylist == true && s.status != QuranAudioStatus.idle;
    if (playing && _playlists == null) {
      final player = ref.read(quranPlaylistPlayerProvider);
      _playlists = ref.listenManual(quranPlaylistsProvider, (_, next) {
        final list = next.value;
        if (list != null) unawaited(player.stopIfGone(list));
      });
      _account = ref.listenManual(quranAccountKeyProvider, (_, now) {
        _accountAtStart ??= now;
        unawaited(player.stopIfAccountChanged(_accountAtStart, now));
      }, fireImmediately: true);
    } else if (!playing && _playlists != null) {
      _playlists!.close();
      _playlists = null;
      _account?.close();
      _account = null;
      _accountAtStart = null;
    }
  }
}
