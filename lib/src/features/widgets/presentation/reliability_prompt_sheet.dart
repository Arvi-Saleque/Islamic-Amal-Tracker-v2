import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../reminders/data/reminder_reliability_service.dart';
import '../../settings/application/phone_reliability.dart';
import '../../settings/presentation/phone_reliability_page.dart';
import '../../settings/presentation/widgets/settings_list.dart';
import '../application/reliability_prompt.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';

enum ReliabilityPromptResult { done, later, neverAgain, seeAll }

/// Asks for the settings that keep the prayer widget and prayer reminders on
/// time while the app is closed. It shows only the ones still missing, with
/// the same rows as the "ফোন যেন রিমাইন্ডার না আটকায়" page, and a link to
/// that page.
///
/// From the automatic prompt, closing without finishing counts as "Later".
/// From Settings ([fromSettings]) closing changes nothing.
Future<void> showReliabilityPromptSheet(
  BuildContext context,
  WidgetRef ref, {
  bool fromSettings = false,
}) async {
  final store = ref.read(reliabilityPromptStoreProvider);
  final result = await showAppBottomSheet<ReliabilityPromptResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ReliabilityPromptSheet(fromSettings: fromSettings),
  );
  if (result == ReliabilityPromptResult.seeAll && context.mounted) {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PhoneReliabilityPage()),
    );
  }
  if (fromSettings) return;
  switch (result) {
    case ReliabilityPromptResult.done:
    case ReliabilityPromptResult.seeAll:
      break;
    case ReliabilityPromptResult.neverAgain:
      await store.neverAgain();
    case ReliabilityPromptResult.later:
    case null:
      await store.snooze(DateTime.now());
  }
}

/// The prompt's row keys (kept from the first version, tests use them).
String _rowKey(PhoneCheck check) => switch (check) {
  PhoneCheck.exactAlarm => 'reliability.exact',
  PhoneCheck.battery => 'reliability.battery',
  PhoneCheck.fullScreen => 'reliability.fullscreen',
  PhoneCheck.autoStart => 'reliability.autostart',
  _ => 'reliability.${check.name}',
};

class ReliabilityPromptSheet extends ConsumerStatefulWidget {
  const ReliabilityPromptSheet({super.key, this.fromSettings = false});

  final bool fromSettings;

  @override
  ConsumerState<ReliabilityPromptSheet> createState() =>
      _ReliabilityPromptSheetState();
}

class _ReliabilityPromptSheetState
    extends ConsumerState<ReliabilityPromptSheet> {
  /// The checks missing when the sheet opened; they stay listed (with ✓)
  /// once done, so the user sees what changed.
  Set<PhoneCheck>? _asked;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(reminderReliabilityStatusProvider).asData?.value;
    final facts = status == null
        ? null
        : phoneCheckFactsFromStatus(
            status,
            autoStartAcknowledged: ref.watch(autoStartAcknowledgedProvider),
          );
    final rows = facts == null
        ? const <PhoneCheckRow>[]
        : phoneCheckRows(facts);
    if (facts != null) {
      _asked ??= {for (final row in phoneCheckPromptRows(rows)) row.check};
    }
    final shown = [
      for (final row in rows)
        if (_asked?.contains(row.check) ?? false) row,
    ];
    final allDone = facts != null && shown.every((row) => row.ready);

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.cardRadius * 1.5),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.textMuted.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Icon(
                  Icons.schedule_rounded,
                  color: tokens.primaryAccent,
                  size: 26,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.reliabilityPromptTitle,
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.reliabilityPromptBody,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (facts == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (shown.isNotEmpty)
              SettingsGroup(
                color: tokens.cardBackgroundSoft,
                children: [
                  for (final row in shown)
                    PhoneCheckTile(
                      key: ValueKey(_rowKey(row.check)),
                      row: row,
                      facts: facts,
                    ),
                ],
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('reliability.see-all'),
                onPressed: () =>
                    Navigator.of(context).pop(ReliabilityPromptResult.seeAll),
                icon: const Icon(Icons.tune_rounded),
                label: Text(l10n.phoneCheckSeeAll),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (allDone || widget.fromSettings)
              FilledButton(
                key: const ValueKey('reliability.close'),
                onPressed: () =>
                    Navigator.of(context).pop(ReliabilityPromptResult.done),
                child: Text(
                  allDone
                      ? l10n.reliabilityPromptAllSet
                      : l10n.reliabilityPromptClose,
                ),
              )
            else
              Row(
                children: [
                  TextButton(
                    key: const ValueKey('reliability.never'),
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(ReliabilityPromptResult.neverAgain),
                    child: Text(
                      l10n.reliabilityPromptNeverAgain,
                      style: TextStyle(color: tokens.textMuted),
                    ),
                  ),
                  const Spacer(),
                  OutlinedButton(
                    key: const ValueKey('reliability.later'),
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(ReliabilityPromptResult.later),
                    child: Text(l10n.reliabilityPromptLater),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
