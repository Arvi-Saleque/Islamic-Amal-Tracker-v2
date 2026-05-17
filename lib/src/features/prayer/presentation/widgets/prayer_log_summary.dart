import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'prayer_helpers.dart';

class PrayerLogSummary extends StatelessWidget {
  const PrayerLogSummary({
    required this.log,
    required this.isExpanded,
    required this.status,
    required this.onNotePressed,
    super.key,
  });

  final PrayerLog log;
  final bool isExpanded;
  final FardStatus status;
  final VoidCallback onNotePressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final statusColor = prayerStatusColor(context, status);
    final title = log.isJumuah
        ? l10n.jumuah
        : prayerNameLabel(l10n, log.prayerName);
    final subtitle = log.isJumuah
        ? l10n.jumuahMode
        : l10n.fardRakat(log.fardRakat);

    return Row(
      children: [
        PremiumCircleStatusBadge(
          icon: prayerStatusIcon(status),
          accent: statusColor,
          active: status != FardStatus.notMarked,
          size: isExpanded ? 60 : 44,
          iconSize: isExpanded ? 34 : 24,
          glow: isExpanded,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style:
                    (isExpanded
                            ? textTheme.headlineSmall
                            : textTheme.titleLarge)
                        ?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (isExpanded)
          PremiumSquareIconButton(
            icon: log.note == null || log.note!.trim().isEmpty
                ? Icons.note_add_outlined
                : Icons.sticky_note_2_rounded,
            tooltip: l10n.note,
            color: log.note == null || log.note!.trim().isEmpty
                ? tokens.warning
                : tokens.prayer,
            onPressed: onNotePressed,
          )
        else
          PremiumCircleStatusBadge(
            icon: Icons.expand_more_rounded,
            accent: status == FardStatus.notMarked
                ? tokens.warning
                : statusColor,
            active: false,
            size: 36,
            iconSize: 24,
          ),
      ],
    );
  }
}
