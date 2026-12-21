import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_mark_palette.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/navigation/premium_bottom_nav_bar.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../data/quran_translation_repository.dart';
import '../domain/quran_collections.dart';
import '../domain/quran_models.dart';
import '../domain/quran_personal.dart';
import '../domain/quran_saved_search.dart';
import 'quran_l10n.dart';
import 'quran_navigation.dart';
import 'quran_note_editor_screen.dart';
import 'widgets/quran_bookmark_actions.dart';
import 'widgets/quran_collection_sheet.dart';
import 'widgets/quran_highlight_sheet.dart';
import 'widgets/quran_list_parts.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_reminder_sheet.dart';
import 'widgets/quran_saved_ayah_card.dart';
import 'widgets/quran_saved_home.dart' show QuranSortButton;
import 'widgets/quran_state_views.dart';

/// Opens "আমার হাইলাইট" inside the current tab (the bottom bar stays),
/// with [colors] already picked in the filter.
Future<void> openQuranHighlights(
  BuildContext context, {
  Set<AppHighlightColor> colors = const {},
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => QuranHighlightsScreen(initialColors: colors),
  ),
);

/// Screen 10, "আমার হাইলাইট": every highlighted ayah as a card in its
/// colour's soft tint with an accent line, a colour filter (any number of
/// colours; "সব" shows all), a search (surah, Arabic or meaning) and the
/// sort. Tap opens the ayah in the reader; ⋯ changes the colour,
/// bookmarks, adds to a collection, writes a note, sets a reminder or
/// removes the highlight (nothing else of the ayah's goes with it).
class QuranHighlightsScreen extends ConsumerStatefulWidget {
  const QuranHighlightsScreen({this.initialColors = const {}, super.key});

  final Set<AppHighlightColor> initialColors;

  @override
  ConsumerState<QuranHighlightsScreen> createState() =>
      _QuranHighlightsScreenState();
}

class _QuranHighlightsScreenState extends ConsumerState<QuranHighlightsScreen> {
  final _search = TextEditingController();
  late final Set<AppHighlightColor> _colors = {...widget.initialColors};
  QuranSavedSort _sort = QuranSavedSort.newest;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggle(AppHighlightColor? color) {
    HapticFeedback.selectionClick();
    setState(() {
      if (color == null) {
        _colors.clear();
      } else if (!_colors.remove(color)) {
        _colors.add(color);
      }
    });
  }

  List<QuranCardAction> _actions(
    AppLocalizations l10n,
    QuranHighlight h, {
    required bool bookmarked,
    required bool hasNote,
  }) => [
    QuranCardAction(
      Icons.palette_outlined,
      l10n.quranHighlightChangeColor,
      () => showQuranHighlightSheet(context, h.ref),
    ),
    if (bookmarked)
      QuranCardAction(
        Icons.bookmark_remove_outlined,
        l10n.quranBookmarkRemove,
        () => quranConfirmRemoveBookmark(context, ref, h.ref),
      )
    else
      QuranCardAction(
        Icons.bookmark_add_outlined,
        l10n.quranBookmarkAdd,
        () => quranBookmarkTap(context, ref, h.ref),
      ),
    QuranCardAction(
      Icons.create_new_folder_outlined,
      l10n.quranAddToCollection,
      () => showQuranCollectionPicker(context, h.ref),
    ),
    QuranCardAction(
      hasNote ? Icons.sticky_note_2_outlined : Icons.edit_note_rounded,
      hasNote ? l10n.quranEditNote : l10n.quranWriteNote,
      () => openQuranNoteEditor(context, h.ref),
    ),
    QuranCardAction(
      Icons.notifications_none_rounded,
      l10n.quranSetReminder,
      () => showQuranReminderSheet(context, h.ref),
    ),
    QuranCardAction(
      Icons.format_color_reset_outlined,
      l10n.quranHighlightRemove,
      () => quranRemoveHighlight(context, ref, h.ref),
      danger: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final async = ref.watch(quranHighlightsProvider);
    final highlights = async.value ?? const <QuranHighlight>[];
    final data = ref.watch(quranDataProvider).value;
    final translations = ref.watch(quranShownTranslationsProvider);
    final bookmarks = {
      for (final b in ref.watch(quranBookmarksProvider).value ?? const [])
        b.ref,
    };
    final noted = {
      for (final n in ref.watch(quranNotesProvider).value ?? const []) n.ref,
    };
    final query = QuranSavedQuery(_search.text);
    bool found(QuranRef r) {
      if (query.isEmpty) return true;
      final valid = data != null && data.isValid(r);
      return query.matches(
        r,
        arabic: valid ? data.text(r) : null,
        meaning: valid && translations.isNotEmpty
            ? translations.first.textAt(data.indexOf(r))
            : null,
      );
    }

    final shown = [
      for (final h in sortQuranSaved(
        highlights,
        _sort,
        refOf: (h) => h.ref,
        savedAt: (h) => h.at,
      ))
        if ((_colors.isEmpty || _colors.contains(h.color)) && found(h.ref)) h,
    ];
    final bottom = kIamBottomNavHeight + kIamFabNavGap + AppSpacing.lg;

    final controls = Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.md,
        tokens.pagePadding,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuranSearchField(
            controller: _search,
            hint: l10n.quranHighlightsSearchHint,
          ),
          const SizedBox(height: AppSpacing.md),
          QuranHighlightFilter(selected: _colors, onToggle: _toggle),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: QuranSortButton<QuranSavedSort>(
              value: _sort,
              labels: {
                QuranSavedSort.newest: l10n.quranSortRecentlyHighlighted,
                QuranSavedSort.oldest: l10n.quranSortOldest,
                QuranSavedSort.mushaf: l10n.quranSortMushaf,
              },
              onChanged: (s) => setState(() => _sort = s),
            ),
          ),
        ],
      ),
    );

    Widget body;
    if (async.isLoading && async.value == null) {
      body = const QuranListSkeleton();
    } else if (async.hasError && async.value == null) {
      body = Padding(
        padding: EdgeInsets.all(tokens.pagePadding),
        child: QuranStateCard(
          icon: Icons.error_outline_rounded,
          title: l10n.quranLoadError,
        ),
      );
    } else if (highlights.isEmpty) {
      body = ListView(
        padding: EdgeInsets.fromLTRB(
          tokens.pagePadding,
          AppSpacing.lg,
          tokens.pagePadding,
          bottom,
        ),
        children: [
          QuranStateCard(
            icon: Icons.border_color_outlined,
            title: l10n.quranHighlightsEmptyTitle,
            body: l10n.quranHighlightsEmptyBody,
          ),
        ],
      );
    } else {
      body = ListView(
        padding: EdgeInsets.only(bottom: bottom),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          controls,
          if (shown.isEmpty)
            Padding(
              padding: EdgeInsets.all(tokens.pagePadding),
              child: QuranStateCard(
                icon: Icons.search_off_rounded,
                title: l10n.quranHighlightsNoMatch,
              ),
            )
          else
            for (final h in shown)
              Padding(
                key: ValueKey('hl-${h.ref.surah}:${h.ref.ayah}'),
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  0,
                  tokens.pagePadding,
                  AppSpacing.md,
                ),
                child: QuranSavedAyahCard(
                  ayah: h.ref,
                  highlight: h.color,
                  onOpen: () =>
                      openQuranReader(context, h.ref, highlight: true),
                  actions: _actions(
                    l10n,
                    h,
                    bookmarked: bookmarks.contains(h.ref),
                    hasNote: noted.contains(h.ref),
                  ),
                ),
              ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            QuranListHeader(
              icon: Icons.border_color_outlined,
              title: l10n.quranMyHighlights,
              subtitle: l10n.quranCollectionAyahCount(
                context.qn(highlights.length),
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// "সব" and the five highlight colours; any number of colours can be on
/// (each with a tick and a ring), none means all.
class QuranHighlightFilter extends StatelessWidget {
  const QuranHighlightFilter({
    required this.selected,
    required this.onToggle,
    super.key,
  });

  final Set<AppHighlightColor> selected;

  /// Null for "সব".
  final ValueChanged<AppHighlightColor?> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final all = selected.isEmpty;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          Semantics(
            selected: all,
            button: true,
            child: Material(
              color: all ? tokens.quranAccent : tokens.quranSoft,
              shape: StadiumBorder(
                side: BorderSide(
                  color: all
                      ? tokens.quranAccent
                      : tokens.quranAccent.withValues(alpha: 0.4),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onToggle(null),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (all) ...[
                        Icon(
                          Icons.check_rounded,
                          size: 20,
                          color: tokens.quranOnAccent,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      Text(
                        l10n.quranSavedFilterAll,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: all ? tokens.quranOnAccent : tokens.quranInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          for (final c in AppHighlightColor.values)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
              child: QuranHighlightSwatch(
                color: c,
                size: 44,
                selected: selected.contains(c),
                label: quranHighlightColorLabel(l10n, c),
                onTap: () => onToggle(c),
              ),
            ),
        ],
      ),
    );
  }
}
