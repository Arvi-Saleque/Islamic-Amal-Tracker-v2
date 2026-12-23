import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_audio_prefs.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_playlist.dart';
import '../quran_l10n.dart';
import 'quran_audio_surah_sheet.dart';
import 'quran_listen_fields.dart';
import 'quran_look.dart';
import 'quran_playlist_parts.dart';
import 'quran_star_badge.dart';

/// "অংশ যোগ করুন" / "অংশ বদলান" (Playlist Phase 06): the app's surah
/// picker, then the whole surah or a "from" and a "to" ayah in their own
/// boxes (the owner's rule: never a typed "2:255"). One ayah becomes an
/// ayah entry, more a range. [save] stores it; a refusal shows in the
/// sheet. True when saved.
Future<bool?> showQuranPlaylistEntrySheet(
  BuildContext context, {
  required Future<void> Function(QuranPlaylistTarget target) save,
  QuranPlaylistEntry? editing,
  int? surah,
}) => showAppBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: context.tokens.pageBackground,
  builder: (_) =>
      QuranPlaylistEntrySheet(save: save, editing: editing, surah: surah),
);

class QuranPlaylistEntrySheet extends ConsumerStatefulWidget {
  const QuranPlaylistEntrySheet({
    required this.save,
    this.editing,
    this.surah,
    super.key,
  });

  final Future<void> Function(QuranPlaylistTarget target) save;
  final QuranPlaylistEntry? editing;
  final int? surah;

  @override
  ConsumerState<QuranPlaylistEntrySheet> createState() =>
      _QuranPlaylistEntrySheetState();
}

class _QuranPlaylistEntrySheetState
    extends ConsumerState<QuranPlaylistEntrySheet> {
  final _from = TextEditingController();
  final _to = TextEditingController();
  late int _surah = widget.editing?.start.surah ?? widget.surah ?? 1;
  late bool _whole =
      widget.editing == null ||
      widget.editing!.kind == QuranPlaylistEntryKind.surah;
  bool _saving = false;
  String? _refused;
  bool _filled = false;

  @override
  void initState() {
    super.initState();
    _from.addListener(_changed);
    _to.addListener(_changed);
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _changed() => setState(() => _refused = null);

  /// The boxes get their first numbers once the Quran data is there.
  void _fill(QuranData data) {
    if (_filled) return;
    _filled = true;
    final e = widget.editing;
    if (e != null && e.kind != QuranPlaylistEntryKind.surah) {
      _from.text = context.qn(e.start.ayah);
      _to.text = context.qn(e.end.ayah);
    } else {
      _from.text = context.qn(1);
      _to.text = context.qn(data.surah(_surah).ayahCount);
    }
  }

  ({QuranPlaylistTarget? target, String? error}) _target(QuranData data) {
    final l10n = AppLocalizations.of(context);
    if (_whole) return (target: QuranPlaylistTarget.surah(_surah), error: null);
    final count = data.surah(_surah).ayahCount;
    final from = int.tryParse(AppNumberFormatter.normalizeDigits(_from.text));
    final to = int.tryParse(AppNumberFormatter.normalizeDigits(_to.text));
    if (from == null || to == null) {
      return (target: null, error: l10n.quranListenNeedBoth);
    }
    if (from < 1 || to < 1 || from > count || to > count) {
      return (
        target: null,
        error: l10n.quranListenAyahLimits(context.qn(count)),
      );
    }
    if (from > to) return (target: null, error: l10n.quranListenOrder);
    if (from == to) {
      return (
        target: QuranPlaylistTarget.ayah(QuranRef(_surah, from)),
        error: null,
      );
    }
    return (
      target: QuranPlaylistTarget.range(
        QuranRange(QuranRef(_surah, from), QuranRef(_surah, to)),
      ),
      error: null,
    );
  }

  Future<void> _pickSurah(QuranData data) async {
    final choice = await ref.read(quranAudioChoiceStoreProvider).load();
    if (!mounted) return;
    final picked = await showQuranAudioSurahSheet(
      context,
      selected: _surah,
      choice: choice,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (picked != _surah) {
        _from.text = context.qn(1);
        _to.text = context.qn(data.surah(picked).ayahCount);
      }
      _surah = picked;
      _refused = null;
    });
  }

  Future<void> _save(QuranPlaylistTarget target) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.save(target);
      if (mounted) Navigator.of(context).pop(true);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _refused = quranPlaylistErrorText(context, e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    if (data == null) {
      return const SizedBox(
        height: 240,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    _fill(data);
    final surah = data.surah(_surah);
    final t = _target(data);
    final message = _refused ?? t.error;
    final count = t.target == null
        ? 0
        : (t.target!.kind == QuranPlaylistEntryKind.surah
              ? surah.ayahCount
              : t.target!.end.ayah - t.target!.start.ayah + 1);
    return Padding(
      padding: EdgeInsets.only(
        left: tokens.pagePadding,
        right: tokens.pagePadding,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.editing == null
                  ? l10n.quranPlaylistAddItem
                  : l10n.quranPlaylistEditItem,
              style: theme.textTheme.titleLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            QuranFieldLabel(l10n.quranListenSurah),
            QuranFieldButton(
              key: const Key('playlist-entry-surah'),
              leading: QuranStarBadge(
                label: context.qn(surah.number),
                color: tokens.quranInk,
                size: 40,
                textStyle: theme.textTheme.labelMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              title: context.surahName(surah.number),
              subtitle: l10n.quranAyahCount(context.qn(surah.ayahCount)),
              onTap: () => unawaited(_pickSurah(data)),
            ),
            const SizedBox(height: AppSpacing.md),
            QuranRangeToggle(
              whole: _whole,
              wholeKey: const Key('playlist-entry-whole'),
              someKey: const Key('playlist-entry-some'),
              onChanged: (whole) => setState(() {
                _whole = whole;
                _refused = null;
              }),
            ),
            if (!_whole) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: QuranAyahInput(
                      key: const Key('playlist-entry-from'),
                      label: l10n.quranListenFromAyah,
                      controller: _from,
                      invalid: t.error != null,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: QuranAyahInput(
                      key: const Key('playlist-entry-to'),
                      label: l10n.quranListenToAyah,
                      controller: _to,
                      invalid: t.error != null,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Text(
              message ?? l10n.quranAyahCount(context.qn(count)),
              key: const Key('playlist-entry-summary'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: message != null
                    ? tokens.readableOn(
                        tokens.dangerColor,
                        tokens.pageBackground,
                      )
                    : tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              key: const Key('playlist-entry-save'),
              onPressed: t.target == null || _saving
                  ? null
                  : () => unawaited(_save(t.target!)),
              style: FilledButton.styleFrom(
                backgroundColor: tokens.quranAccent,
                foregroundColor: tokens.quranOnAccent,
                disabledBackgroundColor: tokens.progressTrack,
                disabledForegroundColor: tokens.textMuted,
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
                      widget.editing == null
                          ? l10n.quranPlaylistAddButton
                          : l10n.save,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: t.target == null
                            ? tokens.textMuted
                            : tokens.quranOnAccent,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
