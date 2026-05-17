import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';

class TimelineAmalStatusBadge extends StatelessWidget {
  const TimelineAmalStatusBadge({required this.isCompleted, super.key});

  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return PremiumSelectablePill(
      label: isCompleted ? l10n.done : l10n.pending,
      selected: isCompleted,
      accent: isCompleted ? tokens.amal : colorScheme.onSurfaceVariant,
      icon: isCompleted ? Icons.check_rounded : Icons.schedule_rounded,
      dense: true,
    );
  }
}
