import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/reader/sequence_reader.dart';
import '../../../dua/presentation/sheets/dua_detail_sheet.dart';
import '../../../dua/utils/dua_l10n_helper.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../models/routine_item_progress.dart';
import '../providers/routine_progress_provider.dart';
import '../widgets/routine_helpers.dart';

// The dua reader of a routine time (routine redesign step 2, 2026-11-14):
// the time's duas one after another, swipe or ‹ › to move, "read, next"
// marks the dua done for today and opens the next one. Built on the app's
// shared SequenceReader (moving sideways), like Quran story mode.

/// One dua of the reader: the routine item and the dua it stands for.
class RoutineDuaRef {
  const RoutineDuaRef({
    required this.trackerItemId,
    required this.duaId,
    required this.title,
  });

  final String trackerItemId;
  final String duaId;
  final String title;
}

/// The duas among [items], in their routine order.
List<RoutineDuaRef> routineDuaRefs(List<RoutineItemProgress> items) => [
  for (final entry in items)
    if (routineDuaId(entry.item) case final duaId?)
      RoutineDuaRef(
        trackerItemId: entry.item.id,
        duaId: duaId,
        title: entry.item.title,
      ),
];

/// Where the reader opens: at [startItemId] when given, else at the first
/// dua not read yet (the first one when all are read).
int routineDuaReaderStart(
  List<RoutineDuaRef> refs,
  List<RoutineItemProgress> items, {
  String? startItemId,
}) {
  if (startItemId != null) {
    final at = refs.indexWhere((ref) => ref.trackerItemId == startItemId);
    if (at >= 0) return at;
  }
  final done = {
    for (final entry in items)
      if (entry.isComplete) entry.item.id,
  };
  final open = refs.indexWhere((ref) => !done.contains(ref.trackerItemId));
  return open < 0 ? 0 : open;
}

/// Opens the reader over the whole screen (above the bottom bar) with the
/// duas of routine time [slot], marked read on [day] (the day the time
/// belongs to: the day before for a time carried over past midnight,
/// routine review #7).
Future<void> openRoutineDuaReader(
  BuildContext context, {
  required RoutineTimeKey slot,
  required DateTime day,
  required String timeName,
  required List<RoutineItemProgress> items,
  String? startItemId,
}) async {
  final refs = routineDuaRefs(items);
  if (refs.isEmpty) return;
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => RoutineDuaReaderPage(
        slot: slot,
        day: day,
        timeName: timeName,
        duas: refs,
        initialIndex: routineDuaReaderStart(
          refs,
          items,
          startItemId: startItemId,
        ),
      ),
    ),
  );
}

class RoutineDuaReaderPage extends ConsumerStatefulWidget {
  const RoutineDuaReaderPage({
    required this.slot,
    required this.day,
    required this.timeName,
    required this.duas,
    required this.initialIndex,
    super.key,
  });

  final RoutineTimeKey slot;

  /// The day the duas are marked read on.
  final DateTime day;
  final String timeName;
  final List<RoutineDuaRef> duas;
  final int initialIndex;

  @override
  ConsumerState<RoutineDuaReaderPage> createState() =>
      _RoutineDuaReaderPageState();
}

class _RoutineDuaReaderPageState extends ConsumerState<RoutineDuaReaderPage> {
  Map<String, DuaEntry>? _entries;
  bool _saving = false;

  int get _count => widget.duas.length;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    final db = ref.read(appDatabaseProvider);
    final ids = {for (final dua in widget.duas) dua.duaId};
    final rows = await (db.select(
      db.duaEntries,
    )..where((e) => e.id.isIn(ids))).get();
    if (!mounted) return;
    setState(() => _entries = {for (final row in rows) row.id: row});
  }

  /// The dua's name in the app's language once its entry is loaded.
  String _titleOf(RoutineDuaRef dua) {
    final entry = _entries?[dua.duaId];
    return entry == null ? dua.title : DuaL10nHelper.entryTitle(context, entry);
  }

  Future<void> _setRead(RoutineDuaRef dua, bool read) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(trackerRepositoryProvider)
          .setDailyAmalCompletion(
            trackerItemId: dua.trackerItemId,
            date: widget.day,
            isCompleted: read,
          );
      if (read) HapticFeedback.lightImpact();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _readAndNext(
    SequenceReaderNav nav,
    RoutineDuaRef dua,
    bool isRead,
  ) async {
    if (!isRead) await _setRead(dua, true);
    if (mounted) nav.next();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    String digits(int value) =>
        AppTimeFormatter.localizeDigits(value.toString(), l10n.localeName);

    final summary = ref
        .watch(routineProgressForDayProvider(widget.day))
        .value?[widget.slot];
    final readIds = {
      for (final entry in summary?.items ?? const <RoutineItemProgress>[])
        if (entry.isComplete) entry.item.id,
    };
    bool isRead(RoutineDuaRef dua) => readIds.contains(dua.trackerItemId);
    final readCount = widget.duas.where(isRead).length;

    return SequenceReader(
      itemCount: _count,
      initialIndex: widget.initialIndex,
      // Sideways, as the routine reader always moved.
      axis: Axis.horizontal,
      title: l10n.duaReaderTitle(widget.timeName),
      positionLabel: (index) => '${digits(index + 1)}/${digits(_count)}',
      finishPositionLabel: '${digits(readCount)}/${digits(_count)}',
      progressBuilder: (context, index) => SequenceReaderDots(
        index: index,
        done: [for (final dua in widget.duas) isRead(dua)],
        accent: tokens.primaryAccent,
      ),
      pageBuilder: (context, page) {
        final dua = widget.duas[page];
        final entries = _entries;
        if (entries == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final entry = entries[dua.duaId];
        if (entry == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                '${dua.title}\n${l10n.duaReaderMissing}',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ),
          );
        }
        return DuaDetailSheet(
          key: ValueKey(entry.id),
          entry: entry,
          category: null,
          state: null,
          reminder: null,
          embedded: true,
        );
      },
      finishBuilder: (context, nav) => _ReaderFinish(
        read: readCount,
        total: _count,
        onBack: () => Navigator.of(context).maybePop(),
        onReadRest: readCount < _count
            ? () => nav.goTo(widget.duas.indexWhere((dua) => !isRead(dua)))
            : null,
      ),
      bottomBuilder: (context, nav) {
        if (nav.onFinish) return const SizedBox.shrink();
        final current = widget.duas[nav.index];
        return _ReaderBar(
          isRead: isRead(current),
          isFirst: nav.isFirst,
          isLast: nav.isLast,
          busy: _saving,
          nextTitle: nav.index + 1 < _count
              ? _titleOf(widget.duas[nav.index + 1])
              : null,
          onPrevious: nav.previous,
          onNext: nav.next,
          onMain: () => _readAndNext(nav, current, isRead(current)),
          onUndo: () => _setRead(current, false),
        );
      },
    );
  }
}

/// ‹  "Read, next"  ›, the next dua's name above, and "undo" on a read one.
class _ReaderBar extends StatelessWidget {
  const _ReaderBar({
    required this.isRead,
    required this.isFirst,
    required this.isLast,
    required this.busy,
    required this.nextTitle,
    required this.onPrevious,
    required this.onNext,
    required this.onMain,
    required this.onUndo,
  });

  final bool isRead;
  final bool isFirst;
  final bool isLast;
  final bool busy;
  final String? nextTitle;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onMain;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.primaryAccent;
    final mainLabel = isRead
        ? (isLast ? l10n.duaReaderFinish : l10n.duaReaderNext)
        : (isLast ? l10n.duaReaderRead : l10n.duaReaderReadNext);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        border: Border(top: BorderSide(color: tokens.borderColor)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (isRead) ...[
                  Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: tokens.successColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    l10n.duaReaderMarkedRead,
                    style: textTheme.labelMedium?.copyWith(
                      color: tokens.successColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: busy ? null : onUndo,
                    style: TextButton.styleFrom(
                      foregroundColor: tokens.textSecondary,
                    ),
                    child: Text(l10n.duaReaderUndo),
                  ),
                ],
                const Spacer(),
                if (nextTitle != null)
                  Flexible(
                    flex: 3,
                    child: Text(
                      l10n.duaReaderUpNext(nextTitle!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: textTheme.labelMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: l10n.duaReaderPrevious,
                  onPressed: isFirst ? null : onPrevious,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: busy ? null : onMain,
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    icon: Icon(
                      isRead
                          ? Icons.arrow_forward_rounded
                          : Icons.check_rounded,
                    ),
                    label: Text(
                      mainLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton.outlined(
                  tooltip: l10n.duaReaderNextTooltip,
                  onPressed: onNext,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// After the last dua: how many were read, back, or the ones left.
class _ReaderFinish extends StatelessWidget {
  const _ReaderFinish({
    required this.read,
    required this.total,
    required this.onBack,
    required this.onReadRest,
  });

  final int read;
  final int total;
  final VoidCallback onBack;
  final VoidCallback? onReadRest;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    String digits(int value) =>
        AppTimeFormatter.localizeDigits(value.toString(), l10n.localeName);
    final allRead = read >= total;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              allRead ? Icons.verified_rounded : Icons.menu_book_rounded,
              size: 64,
              color: allRead ? tokens.successColor : tokens.primaryAccent,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              allRead ? l10n.duaReaderAllReadTitle : l10n.duaReaderSomeLeft,
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.duaReaderReadCount(digits(read), digits(total)),
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (onReadRest != null) ...[
              FilledButton(
                onPressed: onReadRest,
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.primaryAccent,
                  minimumSize: const Size(220, 48),
                ),
                child: Text(l10n.duaReaderReadRest),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            OutlinedButton(
              onPressed: onBack,
              style: OutlinedButton.styleFrom(minimumSize: const Size(220, 48)),
              child: Text(l10n.duaReaderBack),
            ),
          ],
        ),
      ),
    );
  }
}
