import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

// Just a dummy sheet for now since templates require content mapping.
void showRoutineTemplateSheet(BuildContext context, RoutineSlot slot) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _RoutineTemplateSheet(slot: slot),
  );
}

class _RoutineTemplateSheet extends ConsumerWidget {
  const _RoutineTemplateSheet({required this.slot});

  final RoutineSlot slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;

    return PremiumBottomSheet(
      title: 'Templates for ${slot.name}',
      subtitle:
          'Coming soon! You will be able to populate this slot with predefined routines.',
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.build_circle_outlined,
                  size: 64,
                  color: colorScheme.onSurfaceVariant.withOpacity(0.3),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Template engine under construction.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
