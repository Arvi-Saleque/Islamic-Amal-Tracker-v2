import 'package:flutter/material.dart';

import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({required this.status, super.key});

  final GunahStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final marked = status != GunahStatus.notMarked;

    return PremiumSelectablePill(
      label: status.label(l10n),
      selected: marked,
      accent: tokens.reflectionAccent,
      dense: true,
    );
  }
}

GunahStatus reflectionStatusFromValue(String? value) {
  for (final status in GunahStatus.values) {
    if (status.value == value) {
      return status;
    }
  }
  return GunahStatus.notMarked;
}

extension GunahStatusLabel on GunahStatus {
  String label(AppLocalizations l10n) {
    return switch (this) {
      GunahStatus.notMarked => l10n.notMarked,
      GunahStatus.cleanDay => l10n.cleanDay,
      GunahStatus.resisted => l10n.resisted,
      GunahStatus.struggled => l10n.struggled,
      GunahStatus.repented => l10n.repented,
      GunahStatus.needsReflection => l10n.needsReflection,
    };
  }
}
