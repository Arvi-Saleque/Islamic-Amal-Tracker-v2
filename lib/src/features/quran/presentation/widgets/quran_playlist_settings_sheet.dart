import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_audio_prefs.dart';
import '../../data/quran_playlist_store.dart';
import '../../domain/quran_audio.dart';
import '../../domain/quran_audio_playback.dart';
import '../../domain/quran_playlist.dart';
import '../quran_audio_ui_common.dart';
import '../quran_l10n.dart';
import 'quran_audio_reciter_sheet.dart';
import 'quran_listen_fields.dart';
import 'quran_look.dart';
import 'quran_playlist_parts.dart';

/// "শোনার সেটিং" (Playlist Phase 06): a playlist's own reciter, repeats,
/// pause, playlist repeats, speed and where it starts (Phase 05), used by
/// themselves whenever it plays. True when saved.
Future<bool?> showQuranPlaylistSettingsSheet(
  BuildContext context,
  QuranPlaylist playlist,
) => showAppBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: context.tokens.pageBackground,
  builder: (_) => QuranPlaylistSettingsSheet(playlist: playlist),
);

class QuranPlaylistSettingsSheet extends ConsumerStatefulWidget {
  const QuranPlaylistSettingsSheet({required this.playlist, super.key});

  final QuranPlaylist playlist;

  @override
  ConsumerState<QuranPlaylistSettingsSheet> createState() =>
      _QuranPlaylistSettingsSheetState();
}

class _QuranPlaylistSettingsSheetState
    extends ConsumerState<QuranPlaylistSettingsSheet> {
  late QuranPlaylistListening _l =
      widget.playlist.listening ?? const QuranPlaylistListening();
  late String? _reciter = widget.playlist.reciterId;
  late QuranAudioQuality? _quality = widget.playlist.quality;
  QuranAudioChoice _usual = const QuranAudioChoice();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(
      ref.read(quranAudioChoiceStoreProvider).load().then((c) {
        if (mounted) setState(() => _usual = c.checked);
      }),
    );
  }

  Future<void> _pickReciter() async {
    final p = widget.playlist;
    final first = p.entries.isEmpty ? null : p.entries.first;
    final picked = await showQuranAudioReciterSheet(
      context,
      choice: _reciter == null
          ? _usual
          : QuranAudioChoice(reciterId: _reciter!, quality: _quality!),
      surah: first?.start.surah ?? 1,
      from: first?.start.ayah ?? 1,
      to: first?.start.ayah ?? 1,
      remember: false,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _reciter = picked.reciterId;
      _quality = picked.quality;
    });
  }

  Future<void> _save({required bool plain}) async {
    if (_saving) return;
    setState(() => _saving = true);
    final store = ref.read(quranPlaylistStoreProvider);
    final id = widget.playlist.id;
    try {
      await store.setPlaylistAudio(id, reciterId: _reciter, quality: _quality);
      await store.setListening(id, plain ? null : _l);
      if (mounted) Navigator.of(context).pop(true);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      quranPlaylistSnack(context, quranPlaylistErrorText(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final counts = [
      for (final n in quranRepeatChoices)
        (n, quranRepeatCountLabel(context, n)),
    ];
    final own = _reciter != null && _quality != null;
    final reciterName = quranReciterName(
      context,
      own ? _reciter! : _usual.reciterId,
    );
    return Padding(
      padding: EdgeInsets.only(
        left: tokens.pagePadding,
        right: tokens.pagePadding,
        bottom: AppSpacing.lg,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.quranPlaylistSettings,
              style: theme.textTheme.titleLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              l10n.quranPlaylistSettingsHint,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  QuranFieldLabel(l10n.quranPlaylistReciter),
                  QuranFieldButton(
                    key: const Key('playlist-set-reciter'),
                    leading: Icon(
                      Icons.mic_none_rounded,
                      color: tokens.quranInk,
                    ),
                    title: reciterName,
                    subtitle: own
                        ? '${l10n.quranPlaylistReciterOwn} · '
                              '${l10n.quranAudioKbps(context.qn(_quality!.kbps))}'
                        : l10n.quranPlaylistReciterUsual,
                    onTap: () => unawaited(_pickReciter()),
                  ),
                  if (own)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        key: const Key('playlist-set-usual'),
                        onPressed: () => setState(() {
                          _reciter = null;
                          _quality = null;
                        }),
                        child: Text(l10n.quranPlaylistUseUsualReciter),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  _Group<int>(
                    title: l10n.quranPlaylistEachAyah,
                    keyPrefix: 'playlist-set-ayah',
                    value: _l.ayahPlays,
                    choices: counts,
                    onChanged: (v) =>
                        setState(() => _l = _l.copyWith(ayahPlays: v)),
                  ),
                  _Group<QuranGapMode>(
                    title: l10n.quranPlaylistGap,
                    keyPrefix: 'playlist-set-gap',
                    value: _l.gap,
                    choices: [
                      for (final g in QuranGapMode.values)
                        (g, quranGapLabel(context, g)),
                    ],
                    onChanged: (v) => setState(() => _l = _l.copyWith(gap: v)),
                  ),
                  _Group<int>(
                    title: l10n.quranPlaylistWhole,
                    keyPrefix: 'playlist-set-whole',
                    value: _l.playlistPlays,
                    choices: counts,
                    onChanged: (v) =>
                        setState(() => _l = _l.copyWith(playlistPlays: v)),
                  ),
                  _Group<double?>(
                    title: l10n.quranPlaylistSpeed,
                    keyPrefix: 'playlist-set-speed',
                    value: _l.speed,
                    choices: [
                      (null, l10n.quranPlaylistSpeedPlayer),
                      for (final s in quranSpeedChoices)
                        (s, '${context.qn(s)}x'),
                    ],
                    onChanged: (v) => setState(
                      () => _l = v == null
                          ? _l.copyWith(clearSpeed: true)
                          : _l.copyWith(speed: v),
                    ),
                  ),
                  _Group<QuranPlaylistStart>(
                    title: l10n.quranPlaylistStart,
                    keyPrefix: 'playlist-set-start',
                    value: _l.start,
                    choices: [
                      (
                        QuranPlaylistStart.beginning,
                        l10n.quranPlaylistStartBeginning,
                      ),
                      (
                        QuranPlaylistStart.lastPlace,
                        l10n.quranPlaylistStartLast,
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _l = _l.copyWith(start: v)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              key: const Key('playlist-set-save'),
              onPressed: _saving ? null : () => unawaited(_save(plain: false)),
              style: FilledButton.styleFrom(
                backgroundColor: tokens.quranAccent,
                foregroundColor: tokens.quranOnAccent,
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _saving
                  ? SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: tokens.quranOnAccent,
                      ),
                    )
                  : Text(
                      l10n.quranPlaylistSettingsSave,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.quranOnAccent,
                      ),
                    ),
            ),
            if (widget.playlist.listening != null)
              TextButton(
                key: const Key('playlist-set-plain'),
                onPressed: _saving ? null : () => unawaited(_save(plain: true)),
                child: Text(l10n.quranPlaylistSettingsReset),
              ),
          ],
        ),
      ),
    );
  }
}

/// A title and a row of choices, one selected.
class _Group<T> extends StatelessWidget {
  const _Group({
    required this.title,
    required this.keyPrefix,
    required this.value,
    required this.choices,
    required this.onChanged,
  });

  final String title;
  final String keyPrefix;
  final T value;
  final List<(T, String)> choices;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          QuranFieldLabel(title),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (i, (v, label)) in choices.indexed)
                ChoiceChip(
                  key: Key('$keyPrefix-$i'),
                  label: Text(label),
                  selected: v == value,
                  showCheckmark: false,
                  onSelected: (_) => onChanged(v),
                  backgroundColor: tokens.cardBackground,
                  selectedColor: tokens.quranSoft,
                  side: BorderSide(
                    color: v == value ? tokens.quranAccent : tokens.borderColor,
                  ),
                  labelStyle: theme.textTheme.labelLarge?.copyWith(
                    color: v == value ? tokens.quranInk : tokens.textPrimary,
                    fontWeight: v == value ? FontWeight.w700 : FontWeight.w500,
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
