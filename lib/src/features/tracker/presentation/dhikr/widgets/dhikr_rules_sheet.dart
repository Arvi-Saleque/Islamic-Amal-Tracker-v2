import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../../../shared/widgets/layout/premium_bottom_sheet.dart';

/// The "i" next to the Dhikr page's headline: how counting works (the
/// user's rule, 2026-12-07), in plain words.
Future<void> showDhikrRulesSheet(BuildContext context) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const DhikrRulesSheet(),
  );
}

class DhikrRulesSheet extends StatelessWidget {
  const DhikrRulesSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final rules = [
      (
        Icons.schedule_rounded,
        l10n.dhikrRuleTimedTitle,
        l10n.dhikrRuleTimedBody,
      ),
      (
        Icons.hourglass_top_rounded,
        l10n.dhikrRuleEarlyTitle,
        l10n.dhikrRuleEarlyBody,
      ),
      (Icons.task_alt_rounded, l10n.dhikrRuleLateTitle, l10n.dhikrRuleLateBody),
      (
        Icons.all_inclusive_rounded,
        l10n.dhikrRuleAnytimeTitle,
        l10n.dhikrRuleAnytimeBody,
      ),
      (
        Icons.event_busy_rounded,
        l10n.dhikrRulePastTitle,
        l10n.dhikrRulePastBody,
      ),
    ];
    return PremiumBottomSheet(
      title: l10n.dhikrRulesTitle,
      subtitle: l10n.dhikrRulesIntro,
      children: [
        for (final (icon, title, body) in rules) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tokens.dhikrAccent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: tokens.dhikrAccent),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      body,
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ],
    );
  }
}
