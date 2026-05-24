import 'package:flutter/material.dart';

import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({required this.status, super.key});

  final GunahStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    Color bg;
    Color fg;
    Border? border;

    switch (status) {
      case GunahStatus.cleanDay:
        bg = tokens.reflectionAccent.withValues(alpha: 0.12);
        fg = tokens.reflectionAccent;
        break;
      case GunahStatus.resisted:
        bg = colorScheme.primary.withValues(alpha: 0.12);
        fg = colorScheme.primary;
        break;
      case GunahStatus.repented:
        bg = colorScheme.secondary.withValues(alpha: 0.12);
        fg = colorScheme.secondary;
        break;
      case GunahStatus.struggled:
        bg = colorScheme.tertiary.withValues(alpha: 0.15);
        fg = colorScheme.tertiary;
        break;
      case GunahStatus.needsReflection:
        bg = colorScheme.surfaceContainerHighest.withValues(alpha: 0.4);
        fg = colorScheme.onSurfaceVariant;
        border = Border.all(color: colorScheme.outlineVariant);
        break;
      case GunahStatus.notMarked:
        bg = Colors.transparent;
        fg = colorScheme.outline;
        border = Border.all(color: colorScheme.outlineVariant);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: border,
      ),
      child: Text(
        status.label(l10n),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.3,
        ),
      ),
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
