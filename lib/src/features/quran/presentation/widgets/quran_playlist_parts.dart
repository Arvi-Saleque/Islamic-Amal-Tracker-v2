import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/quran_audio_player.dart';
import '../../data/quran_audio_service.dart';
import '../../data/quran_playlist_player.dart';
import '../../domain/quran_audio_playback.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_playlist.dart';
import '../../domain/quran_playlist_sources.dart';
import '../../domain/quran_reading_time.dart';
import '../quran_audio_player_screen.dart';
import '../quran_audio_ui_common.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';

/// Shared words and small pieces of the playlist screens (Playlist Phase
/// 06, docs/notes/quran-playlist.md).

/// An entry's first line: its surah, or "from – to" over several surahs.
String quranPlaylistEntryTitle(BuildContext context, QuranPlaylistEntry e) {
  if (e.start.surah == e.end.surah || e.kind == QuranPlaylistEntryKind.surah) {
    return context.surahName(e.start.surah);
  }
  return '${context.surahName(e.start.surah)} – '
      '${context.surahName(e.end.surah)}';
}

/// An entry's second line: "সম্পূর্ণ সূরা · ৩০ আয়াত", "আয়াত ২৫৫" or
/// "আয়াত ২৮৫–২৮৬ · ২ আয়াত".
String quranPlaylistEntrySubtitle(
  BuildContext context,
  QuranPlaylistEntry e,
  QuranData data,
) {
  final l10n = AppLocalizations.of(context);
  final count = l10n.quranAyahCount(context.qn(e.ayahCountIn(data)));
  return switch (e.kind) {
    QuranPlaylistEntryKind.surah => '${l10n.quranListenWholeSurah} · $count',
    QuranPlaylistEntryKind.ayah => l10n.quranAyahNumberLabel(
      context.qn(e.start.ayah),
    ),
    QuranPlaylistEntryKind.range =>
      '${quranAyahsLabel(context, e.rangeIn(data))} · $count',
  };
}

/// About how long one pass of [p] takes, in minutes (by its words, as the
/// listen page counts).
int quranPlaylistMinutes(QuranPlaylist p, QuranData data) {
  var minutes = 0;
  for (final e in p.entries) {
    final r = e.rangeIn(data);
    minutes += quranMinutesBetween(
      data,
      data.indexOf(r.start),
      data.indexOf(r.end),
    );
  }
  return minutes;
}

/// "৫টি অংশ · ৪৮ আয়াত · প্রায় ১২ মিনিট".
String quranPlaylistMetaLine(
  BuildContext context,
  QuranPlaylist p,
  QuranData? data,
) {
  final l10n = AppLocalizations.of(context);
  if (data == null) return '';
  final meta = l10n.quranPlaylistMeta(
    context.qn(p.entryCount),
    context.qn(p.ayahCountIn(data)),
  );
  if (p.entries.isEmpty) return meta;
  return '$meta · '
      '${l10n.quranPlaylistMinutes(context.qn(quranPlaylistMinutes(p, data)))}';
}

String quranRepeatCountLabel(BuildContext context, int n) {
  final l10n = AppLocalizations.of(context);
  return n == 0
      ? l10n.quranRepeatForever
      : l10n.quranRepeatTimes(context.qn(n));
}

String quranGapLabel(BuildContext context, QuranGapMode g) {
  final l10n = AppLocalizations.of(context);
  return switch (g) {
    QuranGapMode.off => l10n.quranRepeatGapOff,
    QuranGapMode.adaptive => l10n.quranRepeatGapAdaptive,
    _ => l10n.quranRepeatGapSeconds(context.qn(g.fixed!.inSeconds)),
  };
}

/// The settings that differ from a plain play, each in a few words.
List<String> quranPlaylistSettingChips(
  BuildContext context,
  QuranPlaylistListening? l,
) {
  if (l == null) return const [];
  final l10n = AppLocalizations.of(context);
  return [
    if (l.ayahPlays != 1)
      l10n.quranPlaylistChipAyah(quranRepeatCountLabel(context, l.ayahPlays)),
    if (l.gap != QuranGapMode.off)
      l10n.quranPlaylistChipGap(quranGapLabel(context, l.gap)),
    if (l.playlistPlays != 1)
      l10n.quranPlaylistChipWhole(
        quranRepeatCountLabel(context, l.playlistPlays),
      ),
    if (l.speed case final s?) l10n.quranPlaylistChipSpeed(context.qn(s)),
    if (l.start == QuranPlaylistStart.lastPlace) l10n.quranPlaylistChipResume,
  ];
}

/// The words for a refused change.
String quranPlaylistErrorText(BuildContext context, Object error) {
  final l10n = AppLocalizations.of(context);
  if (error is! QuranPlaylistException) return l10n.quranPlaylistErrGeneric;
  return switch (error.error) {
    QuranPlaylistError.emptyName => l10n.quranPlaylistErrNameEmpty,
    QuranPlaylistError.nameTaken => l10n.quranPlaylistErrNameTaken,
    QuranPlaylistError.newerData => l10n.quranPlaylistErrNewer,
    QuranPlaylistError.accountChanged => l10n.quranPlaylistErrAccount,
    QuranPlaylistError.invalidReference => l10n.quranListenNeedBoth,
    _ => l10n.quranPlaylistErrGeneric,
  };
}

void quranPlaylistSnack(
  BuildContext context,
  String text, {
  SnackBarAction? action,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), action: action));
}

/// Runs a store change; a refusal shows as a snack bar. Null when it was
/// refused.
Future<T?> quranPlaylistRun<T>(
  BuildContext context,
  Future<T> Function() change,
) async {
  try {
    return await change();
  } on Object catch (e) {
    if (context.mounted) {
      quranPlaylistSnack(context, quranPlaylistErrorText(context, e));
    }
    return null;
  }
}

/// Plays [p] on the shared player, as its settings say (or from an entry
/// or an ayah in it); a refusal shows as a snack bar. The media
/// notification opens the full player.
Future<bool> quranPlaylistPlay(
  BuildContext context,
  WidgetRef ref,
  QuranPlaylist p, {
  int? entryIndex,
  QuranRef? ayah,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final host = ref.read(quranAudioHostProvider);
  quranAudioOpenPlayerOnNotificationTap(
    host,
    Navigator.of(context, rootNavigator: true),
  );
  final error = await ref
      .read(quranPlaylistPlayerProvider)
      .play(
        p,
        QuranAudioLabels(bangla: context.isBangla),
        entryIndex: entryIndex,
        ayah: ayah,
      );
  if (error == null) return true;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(switch (error) {
          QuranPlaylistPlayError.empty => l10n.quranPlaylistPlayEmpty,
          QuranPlaylistPlayError.cannotPlan => l10n.quranPlaylistPlayNoSource,
          QuranPlaylistPlayError.player => l10n.quranPlaylistPlayFailed,
        }),
      ),
    );
  return false;
}

/// Asks for a playlist's name; null when cancelled. Refusals (empty,
/// taken) come back from [save] and show under the field.
Future<T?> showQuranPlaylistNameDialog<T>(
  BuildContext context, {
  required String title,
  required String action,
  required Future<T> Function(String name) save,
  String initial = '',
}) => showDialog<T>(
  context: context,
  useRootNavigator: true,
  builder: (_) => _NameDialog<T>(
    title: title,
    action: action,
    save: save,
    initial: initial,
  ),
);

class _NameDialog<T> extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.action,
    required this.save,
    required this.initial,
  });

  final String title;
  final String action;
  final Future<T> Function(String name) save;
  final String initial;

  @override
  State<_NameDialog<T>> createState() => _NameDialogState<T>();
}

class _NameDialogState<T> extends State<_NameDialog<T>> {
  late final _text = TextEditingController(text: widget.initial);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.save(_text.text);
      if (mounted) Navigator.of(context).pop(result);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = quranPlaylistErrorText(context, e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('playlist-name-field'),
        controller: _text,
        autofocus: true,
        maxLength: quranPlaylistNameMax,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: l10n.quranPlaylistNameHint,
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('playlist-name-save'),
          onPressed: _busy ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: tokens.quranAccent,
            foregroundColor: tokens.quranOnAccent,
          ),
          child: Text(widget.action),
        ),
      ],
    );
  }
}

/// Asks before a playlist is deleted; says that nothing else goes.
Future<bool> quranConfirmDeletePlaylist(
  BuildContext context,
  QuranPlaylist p,
) async {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final ok = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.quranPlaylistDeleteTitle(p.name)),
      content: Text(l10n.quranPlaylistDeleteBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          key: const Key('playlist-delete-yes'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(foregroundColor: tokens.dangerColor),
          child: Text(l10n.quranDeleteAction),
        ),
      ],
    ),
  );
  return ok == true;
}

/// The playlist's icon tile: a soft square with the queue icon.
class QuranPlaylistTile extends StatelessWidget {
  const QuranPlaylistTile({this.size = 56, this.playing = false, super.key});

  final double size;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: tokens.quranAccent.withValues(alpha: 0.35)),
      ),
      child: Icon(
        playing ? Icons.graphic_eq_rounded : Icons.queue_music_rounded,
        color: tokens.quranInk,
        size: size * 0.5,
      ),
    );
  }
}

/// Small rounded labels for a playlist's own settings.
class QuranPlaylistChips extends StatelessWidget {
  const QuranPlaylistChips({required this.labels, super.key});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final l in labels)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: tokens.quranSoft,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              l,
              style: theme.textTheme.labelMedium?.copyWith(
                color: tokens.quranInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

/// Runs [f] without waiting (for callbacks).
void quranLater(Future<void> Function() f) => unawaited(f());

/// Rebuilds [builder] with the shared player's state (null while nothing
/// was ever played), without making the player.
class QuranAudioStateBuilder extends ConsumerWidget {
  const QuranAudioStateBuilder({required this.builder, super.key});

  final Widget Function(BuildContext context, QuranAudioState? state) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final host = ref.watch(quranAudioHostProvider);
    return ValueListenableBuilder<QuranAudioController?>(
      valueListenable: host.controllerListenable,
      builder: (context, c, _) => c == null
          ? builder(context, null)
          : ValueListenableBuilder<QuranAudioState>(
              valueListenable: c,
              builder: (context, s, _) => builder(context, s),
            ),
    );
  }
}

/// The saved playlist [s] is playing (or paused in), or null.
String? quranPlayingPlaylistId(QuranAudioState? s) {
  final queue = s?.plan?.queue;
  if (s == null || queue == null || queue.source.isTransient) return null;
  if (s.status == QuranAudioStatus.idle) return null;
  return queue.playlistId;
}

/// Plays a collection or bookmarks directly (never saved), from [start];
/// says what was left out, or why it didn't start.
Future<void> quranPlayPicked(
  BuildContext context,
  WidgetRef ref,
  Future<(QuranPlaylistPick, QuranPlaylistPlayError?)> Function(
    QuranAudioLabels labels,
  )
  start,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  quranAudioOpenPlayerOnNotificationTap(
    ref.read(quranAudioHostProvider),
    Navigator.of(context, rootNavigator: true),
  );
  final (pick, error) = await start(QuranAudioLabels(bangla: context.isBangla));
  final text = switch (error) {
    QuranPlaylistPlayError.empty => l10n.quranPlaylistPlayEmpty,
    QuranPlaylistPlayError.cannotPlan => l10n.quranPlaylistPlayNoSource,
    QuranPlaylistPlayError.player => l10n.quranPlaylistPlayFailed,
    null when pick.excluded.isNotEmpty => l10n.quranPlaylistLeftOut(
      context.qn(pick.excluded.length),
    ),
    null => null,
  };
  if (text == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// "সব শুনুন" and "প্লেলিস্টে যোগ" side by side (a collection, the
/// bookmarks).
class QuranListenAllRow extends StatelessWidget {
  const QuranListenAllRow({
    required this.onListen,
    required this.onAdd,
    super.key,
  });

  final VoidCallback onListen;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    ButtonStyle style({required bool primary}) => OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      backgroundColor: primary ? tokens.quranSoft : tokens.cardBackground,
      foregroundColor: tokens.textPrimary,
      side: BorderSide(
        color: primary
            ? tokens.quranAccent
            : tokens.quranAccent.withValues(alpha: 0.4),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      textStyle: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    );
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('listen-all'),
            onPressed: onListen,
            style: style(primary: true),
            icon: Icon(Icons.headphones_rounded, color: tokens.quranInk),
            label: Text(l10n.quranPlaylistListenAll),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('listen-all-add'),
            onPressed: onAdd,
            style: style(primary: false),
            icon: Icon(Icons.playlist_add_rounded, color: tokens.quranInk),
            label: Text(l10n.quranPlaylistAddShort),
          ),
        ),
      ],
    );
  }
}
