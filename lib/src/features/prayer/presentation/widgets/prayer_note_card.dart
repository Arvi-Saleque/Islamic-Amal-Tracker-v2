import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/prayer_repository.dart';
import '../providers/prayer_mutation_controller.dart';
import 'prayer_helpers.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

class PrayerNoteCard extends ConsumerWidget {
  const PrayerNoteCard({required this.log, super.key});

  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return PremiumInfoStrip(
      icon: Icons.edit_note_rounded,
      accent: tokens.warning,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.note,
                  style: textTheme.titleMedium?.copyWith(
                    color: tokens.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  log.note!,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                    height: AppLineHeights.normal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          PremiumSquareIconButton(
            icon: Icons.edit_rounded,
            tooltip: l10n.note,
            color: tokens.warning,
            onPressed: () => showPrayerNoteSheet(context, ref, log),
          ),
        ],
      ),
    );
  }
}

Future<void> showPrayerNoteSheet(
  BuildContext context,
  WidgetRef ref,
  PrayerLog log,
) async {
  final controller = TextEditingController(text: log.note ?? '');
  final l10n = AppLocalizations.of(context);

  await showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    builder: (context) {
      final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

      return Padding(
        padding: EdgeInsets.only(bottom: bottomPadding),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.prayerNoteTitle(
                  log.isJumuah
                      ? l10n.jumuah
                      : prayerNameLabel(l10n, log.prayerName),
                ),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.lg),
              PremiumTextField(
                controller: controller,
                maxLines: 4,
                labelText: l10n.note,
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: Navigator.of(context).pop,
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final saved = await ref
                            .read(prayerMutationControllerProvider.notifier)
                            .runMutation(
                              context: context,
                              key: '${log.id}_note',
                              action: () => ref
                                  .read(prayerRepositoryProvider)
                                  .updateNote(
                                    prayerLogId: log.id,
                                    enforcePrayerPageEditWindow: true,
                                    note: controller.text,
                                  ),
                            );
                        if (saved && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  controller.dispose();
}
