import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/premium_widgets.dart';

/// One routine time in a by-time view (Amal, Dhikr, Reading pages): a
/// header with its progress, and its items when open.
class TimeSectionCard extends StatelessWidget {
  const TimeSectionCard({
    required this.title,
    required this.done,
    required this.total,
    required this.isNow,
    required this.open,
    required this.onTap,
    required this.children,
    this.accent,
    super.key,
  });

  final String title;
  final int done;
  final int total;
  final bool isNow;
  final bool open;
  final VoidCallback onTap;
  final List<Widget> children;

  /// The page's colour (default: amal).
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = this.accent ?? tokens.amal;
    String n(int value) =>
        AppTimeFormatter.localizeDigits('$value', l10n.localeName);
    final complete = total > 0 && done == total;

    return PremiumCard(
      accent: accent,
      selected: open,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: complete ? accent : tokens.borderStrongColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        title,
                        style: textTheme.titleSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isNow) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(
                            tokens.pillRadius,
                          ),
                        ),
                        child: Text(
                          l10n.amalSunNow,
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Text(
                      '${n(done)}/${n(total)}',
                      style: textTheme.labelMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                    Icon(
                      open
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: tokens.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open) ...[
            const SizedBox(height: AppSpacing.xs),
            ...children,
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}
