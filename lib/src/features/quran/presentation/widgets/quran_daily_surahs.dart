import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_reader_store.dart';
import '../../domain/quran_daily_items.dart';
import '../quran_l10n.dart';
import '../quran_navigation.dart';
import '../quran_open.dart';
import 'quran_look.dart';
import 'quran_surah_picker.dart';

/// "প্রতিদিনের তিলাওয়াত": the surahs and ayahs the user reads at set times
/// (Al-Kahf on Friday, Al-Mulk before sleep, Ayat al-Kursi after prayer),
/// three to a row. "সাজান" lets the user choose and order them; the list
/// is kept with the other Quran settings.
class QuranDailySurahs extends ConsumerWidget {
  const QuranDailySurahs({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final items =
        ref.watch(quranDailyItemsProvider).value ?? quranDefaultDailyItems;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.quranDailyRecitation,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => showQuranDailyEditor(context, items),
                style: TextButton.styleFrom(
                  foregroundColor: tokens.quranInk,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(l10n.quranArrange),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (items.isEmpty)
            OutlinedButton.icon(
              onPressed: () => showQuranDailyEditor(context, items),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.quranArrangeAdd),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = AppSpacing.sm;
                final width = (constraints.maxWidth - gap * 2) / 3;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final item in items)
                      SizedBox(
                        width: width,
                        child: _DailyCard(item: item),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

/// The icon of a daily item: a mosque for Friday's Al-Kahf, a moon for
/// the night, a book for the rest.
IconData quranDailyIcon(QuranDailyItem item) => switch (quranDailyWhen(item)) {
  QuranDailyWhen.friday => Icons.mosque_outlined,
  QuranDailyWhen.beforeSleep ||
  QuranDailyWhen.afterIsha ||
  QuranDailyWhen.night => Icons.bedtime_outlined,
  QuranDailyWhen.afterPrayer => Icons.auto_stories_outlined,
  QuranDailyWhen.anyTime => Icons.wb_sunny_outlined,
  null => Icons.menu_book_outlined,
};

/// Opens a daily item: a whole surah the way the reader chose, a part in
/// the reader on those ayahs only.
void openQuranDailyItem(
  BuildContext context,
  WidgetRef ref,
  QuranDailyItem item,
) {
  final range = item.range;
  if (range == null || range.isSingleAyah) {
    openQuranAt(context, ref, item.start, highlight: range != null);
  } else {
    openQuranRange(context, range);
  }
}

class _DailyCard extends ConsumerWidget {
  const _DailyCard({required this.item});

  final QuranDailyItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final name = context.dailyItemName(item);
    final note = context.dailyItemNote(item);
    return Semantics(
      button: true,
      label: '$name, $note',
      child: Material(
        color: tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: tokens.borderColor),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => openQuranDailyItem(context, ref, item),
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.md,
              ),
              child: Column(
                children: [
                  Icon(quranDailyIcon(item), color: tokens.quranInk, size: 28),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    note,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the "সাজান" sheet for [current].
Future<void> showQuranDailyEditor(
  BuildContext context,
  List<QuranDailyItem> current,
) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: context.tokens.pageBackground,
    builder: (_) => QuranDailyEditor(initial: current),
  );
}

/// Pick and order the daily items: drag to reorder, ✕ to remove, add from
/// the usual ones or any surah. Saved only on "সংরক্ষণ করুন".
class QuranDailyEditor extends ConsumerStatefulWidget {
  const QuranDailyEditor({required this.initial, super.key});

  final List<QuranDailyItem> initial;

  @override
  ConsumerState<QuranDailyEditor> createState() => _QuranDailyEditorState();
}

class _QuranDailyEditorState extends ConsumerState<QuranDailyEditor> {
  late final List<QuranDailyItem> _items = [...widget.initial];

  void _add(QuranDailyItem item) {
    if (_items.contains(item)) return;
    setState(() => _items.add(item));
  }

  Future<void> _addOther() async {
    final surah = await showQuranSurahPicker(context);
    if (surah != null && mounted) _add(QuranDailyItem.surah(surah));
  }

  Future<void> _save() async {
    await ref.read(quranReaderStoreProvider).saveDailyItems(_items);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final suggestions = [
      for (final s in quranSuggestedDailyItems)
        if (!_items.contains(s)) s,
    ];

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              tokens.pagePadding,
              AppSpacing.md,
              tokens.pagePadding,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.quranArrangeTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.quranArrangeHint,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: CustomScrollView(
              slivers: [
                if (_items.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.pagePadding,
                      vertical: AppSpacing.md,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        l10n.quranArrangeEmpty,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.pagePadding,
                    ),
                    sliver: SliverReorderableList(
                      itemCount: _items.length,
                      onReorder: (from, to) => setState(() {
                        final item = _items.removeAt(from);
                        _items.insert(to > from ? to - 1 : to, item);
                      }),
                      itemBuilder: (context, i) {
                        final item = _items[i];
                        return Padding(
                          key: ValueKey(item.key),
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _EditorRow(
                            index: i,
                            item: item,
                            onRemove: () => setState(() => _items.removeAt(i)),
                          ),
                        );
                      },
                    ),
                  ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.pagePadding,
                    AppSpacing.md,
                    tokens.pagePadding,
                    AppSpacing.lg,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.quranArrangeAdd,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (final s in suggestions)
                              ActionChip(
                                avatar: Icon(
                                  Icons.add_rounded,
                                  size: 18,
                                  color: tokens.quranInk,
                                ),
                                label: Text(context.dailyItemName(s)),
                                onPressed: () => _add(s),
                              ),
                            ActionChip(
                              avatar: Icon(
                                Icons.search_rounded,
                                size: 18,
                                color: tokens.quranInk,
                              ),
                              label: Text(l10n.quranArrangeOtherSurah),
                              onPressed: _addOther,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              tokens.pagePadding,
              AppSpacing.sm,
              tokens.pagePadding,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(
                      () => _items
                        ..clear()
                        ..addAll(quranDefaultDailyItems),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: Text(l10n.quranArrangeReset),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: tokens.quranAccent,
                      foregroundColor: tokens.quranOnAccent,
                    ),
                    child: Text(l10n.quranArrangeSave),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorRow extends StatelessWidget {
  const _EditorRow({
    required this.index,
    required this.item,
    required this.onRemove,
  });

  final int index;
  final QuranDailyItem item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final name = context.dailyItemName(item);
    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: tokens.borderColor),
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              child: SizedBox.square(
                dimension: 48,
                child: Icon(
                  Icons.drag_indicator_rounded,
                  color: tokens.textSecondary,
                ),
              ),
            ),
            Icon(quranDailyIcon(item), color: tokens.quranInk, size: 22),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    context.dailyItemNote(item),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.quranRemoveItem(name),
              onPressed: onRemove,
              icon: Icon(Icons.close_rounded, color: tokens.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
