import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_mark_palette.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_reader_store.dart';
import '../../domain/quran_models.dart';
import 'quran_collection_sheet.dart';
import 'quran_look.dart';

/// A highlight colour's name, for screen readers.
String quranHighlightColorLabel(
  AppLocalizations l10n,
  AppHighlightColor color,
) => switch (color) {
  AppHighlightColor.yellow => l10n.quranColorYellow,
  AppHighlightColor.green => l10n.quranColorGreen,
  AppHighlightColor.blue => l10n.quranColorBlue,
  AppHighlightColor.purple => l10n.quranColorPurple,
  AppHighlightColor.pink => l10n.quranColorPink,
};

/// Screen 04, "হাইলাইট": five soft colours; the picked one shows on the
/// ayah behind the sheet at once (live preview), and "সংরক্ষণ করুন"
/// keeps it. "হাইলাইট সরান" shows only for an ayah already highlighted.
/// A bookmark is not needed, and nothing else on the ayah changes.
Future<void> showQuranHighlightSheet(BuildContext context, QuranRef ayah) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    barrierColor: Colors.black.withValues(alpha: 0.2),
    builder: (_) => _HighlightSheet(parentContext: context, ayah: ayah),
  );
}

class _HighlightSheet extends ConsumerStatefulWidget {
  const _HighlightSheet({required this.parentContext, required this.ayah});

  final BuildContext parentContext;
  final QuranRef ayah;

  @override
  ConsumerState<_HighlightSheet> createState() => _HighlightSheetState();
}

class _HighlightSheetState extends ConsumerState<_HighlightSheet> {
  AppHighlightColor? _picked;
  bool _started = false;
  late final QuranHighlightDraft _draft;

  @override
  void initState() {
    super.initState();
    _draft = ref.read(quranHighlightDraftProvider.notifier);
  }

  @override
  void dispose() {
    // Closing in any way drops the preview (a save already wrote it),
    // once the tree is done changing.
    final draft = _draft;
    Future.microtask(draft.clear);
    super.dispose();
  }

  void _pick(AppHighlightColor color) {
    HapticFeedback.selectionClick();
    setState(() => _picked = color);
    _draft.set((widget.ayah, color));
  }

  void _snack(String text, {SnackBarAction? action}) {
    final context = widget.parentContext;
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  Future<void> _save() async {
    final color = _picked;
    if (color == null) return;
    final l10n = AppLocalizations.of(context);
    await ref.read(quranReaderStoreProvider).setHighlight(widget.ayah, color);
    if (!mounted) return;
    Navigator.of(context).pop();
    _snack(l10n.quranHighlightSaved);
  }

  Future<void> _remove() async {
    final l10n = AppLocalizations.of(context);
    final store = ref.read(quranReaderStoreProvider);
    final removed = await store.removeHighlight(widget.ayah);
    if (!mounted) return;
    Navigator.of(context).pop();
    _snack(
      l10n.quranHighlightRemoved,
      action: removed == null
          ? null
          : SnackBarAction(
              label: l10n.quranFindUndo,
              onPressed: () => store.restoreHighlight(removed),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final highlights = ref.watch(quranHighlightsProvider).value;
    final saved = highlights
        ?.where((h) => h.ref == widget.ayah)
        .firstOrNull
        ?.color;
    if (!_started && highlights != null) {
      _started = true;
      _picked = saved;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: tokens.quranSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.border_color_outlined,
                  color: tokens.quranInk,
                  size: 26,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.quranHighlight,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      quranShortAyahLabel(context, widget.ayah),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: tokens.quranInk),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.quranHighlightPickColor,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final c in AppHighlightColor.values)
                QuranHighlightSwatch(
                  color: c,
                  selected: c == _picked,
                  size: 56,
                  label: quranHighlightColorLabel(l10n, c),
                  onTap: () => _pick(c),
                ),
            ],
          ),
          if (saved != null) ...[
            const SizedBox(height: AppSpacing.md),
            ListTile(
              contentPadding: EdgeInsets.zero,
              minTileHeight: 52,
              leading: Icon(
                Icons.format_color_reset_outlined,
                color: tokens.textSecondary,
              ),
              title: Text(
                l10n.quranHighlightRemove,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: _remove,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          QuranPrimaryButton(
            icon: Icons.check_rounded,
            label: l10n.quranSaveChoice,
            onPressed: _picked == null || _picked == saved ? null : _save,
          ),
        ],
      ),
    );
  }
}

/// A round swatch of a highlight colour; a picked one has a ring and a
/// tick.
class QuranHighlightSwatch extends StatelessWidget {
  const QuranHighlightSwatch({
    required this.color,
    required this.selected,
    required this.label,
    required this.onTap,
    this.size = 48,
    super.key,
  });

  final AppHighlightColor color;
  final bool selected;
  final String label;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: size / 2 + 4,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: tokens.highlightSwatch(color),
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? tokens.highlightInk(color)
                  : tokens.highlightAccent(color).withValues(alpha: 0.25),
              width: selected ? 2.5 : 1,
            ),
          ),
          child: selected
              ? Icon(
                  Icons.check_rounded,
                  color: tokens.highlightInk(color),
                  size: size * 0.5,
                )
              : null,
        ),
      ),
    );
  }
}

/// A highlighted ayah's look: the soft tint and a thin accent line at
/// its start (the text keeps its own colours). Without [color], the same
/// room with nothing drawn, so the text does not move when it changes.
class QuranHighlightFrame extends StatelessWidget {
  const QuranHighlightFrame({
    required this.color,
    required this.child,
    this.radius = AppRadius.lg,
    this.padding = const EdgeInsetsDirectional.fromSTEB(
      AppSpacing.md,
      AppSpacing.sm,
      AppSpacing.sm,
      AppSpacing.sm,
    ),
    super.key,
  });

  final AppHighlightColor? color;
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = color;
    final tokens = context.tokens;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c == null
            ? tokens.cardBackground.withValues(alpha: 0)
            : tokens.highlightTint(c),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4),
            child: Padding(padding: padding, child: child),
          ),
          if (c != null)
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: ColoredBox(color: tokens.highlightAccent(c)),
            ),
        ],
      ),
    );
  }
}

/// Removes [ayah]'s highlight with an undo. Its bookmark, note,
/// collections and reminder stay.
Future<void> quranRemoveHighlight(
  BuildContext context,
  WidgetRef ref,
  QuranRef ayah,
) async {
  final l10n = AppLocalizations.of(context);
  final store = ref.read(quranReaderStoreProvider);
  final removed = await store.removeHighlight(ayah);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.quranHighlightRemoved),
        action: removed == null
            ? null
            : SnackBarAction(
                label: l10n.quranFindUndo,
                onPressed: () => store.restoreHighlight(removed),
              ),
      ),
    );
}
