import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/routine_items_provider.dart';
import 'widgets/routine_body.dart';

export 'models/routine_slot_pick_result.dart';
export 'sheets/routine_slot_picker_dialog.dart';
export 'widgets/routine_helpers.dart';

class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routineItems = ref.watch(routineItemsProvider);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      children: [
        PremiumScreenHeader(
          title: l10n.routines,
          subtitle: l10n.routinesSubtitle,
          icon: Icons.view_timeline_outlined,
          accent: tokens.amal,
        ),
        const SizedBox(height: AppSpacing.lg),
        routineItems.when(
          data: (grouped) {
            if (grouped.isEmpty) {
              return PremiumEmptyState(
                icon: Icons.view_timeline_outlined,
                title: l10n.noRoutinesYet,
                body: l10n.noRoutinesDescription,
                accentColor: tokens.amal,
              );
            }
            return RoutineBody(grouped: grouped);
          },
          loading: () => PremiumLoadingCard(accentColor: tokens.amal),
          error: (e, _) => PremiumErrorCard(message: e.toString()),
        ),
      ],
    );
  }
}
