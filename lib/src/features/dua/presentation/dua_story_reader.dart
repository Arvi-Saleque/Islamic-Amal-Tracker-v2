import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/reader/sequence_reader.dart';
import '../utils/dua_l10n_helper.dart';
import 'sheets/dua_detail_sheet.dart';

/// Search results one after another (the owner, 2026-12-18): a tap on any
/// dua found opens it in the one-after-another reader; swipe up for the
/// next, down for the one before, through all of them.
Future<void> openDuaSearchStory(
  BuildContext context, {
  required List<DuaEntry> entries,
  required int index,
  required String query,
  required DuaCategory? Function(DuaEntry entry) categoryOf,
  required Map<String, DuaUserState> states,
  required Map<String, ReminderRule> reminders,
}) {
  if (entries.isEmpty) return Future.value();
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => DuaSearchStory(
        entries: entries,
        initialIndex: index,
        query: query,
        categoryOf: categoryOf,
        states: states,
        reminders: reminders,
      ),
    ),
  );
}

class DuaSearchStory extends StatelessWidget {
  const DuaSearchStory({
    required this.entries,
    required this.initialIndex,
    required this.query,
    required this.categoryOf,
    required this.states,
    required this.reminders,
    super.key,
  });

  final List<DuaEntry> entries;
  final int initialIndex;
  final String query;
  final DuaCategory? Function(DuaEntry entry) categoryOf;
  final Map<String, DuaUserState> states;
  final Map<String, ReminderRule> reminders;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    String digits(int value) =>
        AppTimeFormatter.localizeDigits('$value', l10n.localeName);
    final count = entries.length;

    return SequenceReader(
      itemCount: count,
      initialIndex: initialIndex,
      title: l10n.duaStoryTitle(query.trim()),
      positionLabel: (i) => '${digits(i + 1)}/${digits(count)}',
      pageBuilder: (context, i) {
        final entry = entries[i];
        return DuaDetailSheet(
          key: ValueKey(entry.id),
          entry: entry,
          category: categoryOf(entry),
          state: states[entry.id],
          reminder: reminders[entry.id],
          searchQuery: query,
          embedded: true,
        );
      },
      bottomBuilder: (context, nav) => SequenceReaderBar(
        nav: nav,
        axis: Axis.vertical,
        previousTooltip: l10n.duaReaderPrevious,
        nextTooltip: l10n.duaReaderNextTooltip,
        hint: nav.onFinish
            ? null
            : nav.isLast
            ? null
            : nav.isFirst
            ? l10n.duaStoryHint
            : l10n.duaReaderUpNext(
                DuaL10nHelper.entryTitle(context, entries[nav.index + 1]),
              ),
      ),
      finishBuilder: (context, nav) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_rounded, size: 64, color: tokens.success),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.duaStoryDone,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.primaryAccent,
                  minimumSize: const Size(220, 48),
                ),
                child: Text(l10n.duaStoryBack),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
