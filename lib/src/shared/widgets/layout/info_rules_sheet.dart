import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';
import 'app_bottom_sheet.dart';
import 'premium_bottom_sheet.dart';

/// One rule on an [InfoRulesSheet]: an icon, a short title and its text.
class InfoRule {
  const InfoRule(this.icon, this.title, this.body);

  final IconData icon;
  final String title;
  final String body;
}

/// Opens an [InfoRulesSheet] (the "i" next to a page's headline).
Future<void> showInfoRulesSheet(
  BuildContext context, {
  required String title,
  String? intro,
  required List<InfoRule> rules,
  Color? accent,
}) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => InfoRulesSheet(
      title: title,
      intro: intro,
      rules: rules,
      accent: accent,
    ),
  );
}

/// How a feature works, in plain words: a title, a line under it and one
/// row per rule (the Dhikr page and the challenge record, 2026-12-07).
class InfoRulesSheet extends StatelessWidget {
  const InfoRulesSheet({
    required this.title,
    required this.rules,
    this.intro,
    this.accent,
    super.key,
  });

  final String title;
  final String? intro;
  final List<InfoRule> rules;

  /// The page's colour (default: the primary accent).
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = this.accent ?? tokens.primaryAccent;
    return PremiumBottomSheet(
      title: title,
      subtitle: intro,
      children: [
        for (final rule in rules) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(rule.icon, size: 18, color: accent),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rule.title,
                      style: textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rule.body,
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
