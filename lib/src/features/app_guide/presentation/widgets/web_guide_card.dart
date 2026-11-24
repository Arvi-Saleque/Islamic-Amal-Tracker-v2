import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_links.dart';

/// "পুরো গাইড": the full user guide on the website (pictures, PDF), in the
/// app's language. On the App guide and FAQ pages; Home has its own
/// one-time card.
class WebGuideCard extends StatelessWidget {
  const WebGuideCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: tokens.primaryAccent.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: InkWell(
        key: const ValueKey('web-guide-card'),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        onTap: () => openWebGuide(context),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: tokens.primaryAccent.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.menu_book_rounded,
                color: tokens.primaryAccent,
                size: 28,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.webGuideTitle,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.webGuideSubtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(Icons.open_in_new_rounded, color: tokens.primaryAccent),
            ],
          ),
        ),
      ),
    );
  }
}
