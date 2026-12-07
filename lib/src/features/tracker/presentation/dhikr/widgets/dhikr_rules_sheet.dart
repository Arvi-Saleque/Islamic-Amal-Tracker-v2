import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/layout/info_rules_sheet.dart';

/// The "i" next to the Dhikr page's headline: how counting works (the
/// user's rule, 2026-12-07), in plain words.
Future<void> showDhikrRulesSheet(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showInfoRulesSheet(
    context,
    title: l10n.dhikrRulesTitle,
    intro: l10n.dhikrRulesIntro,
    rules: dhikrRules(l10n),
    accent: context.tokens.dhikrAccent,
  );
}

/// The rules [showDhikrRulesSheet] shows.
List<InfoRule> dhikrRules(AppLocalizations l10n) => [
  InfoRule(
    Icons.schedule_rounded,
    l10n.dhikrRuleTimedTitle,
    l10n.dhikrRuleTimedBody,
  ),
  InfoRule(
    Icons.hourglass_top_rounded,
    l10n.dhikrRuleEarlyTitle,
    l10n.dhikrRuleEarlyBody,
  ),
  InfoRule(
    Icons.task_alt_rounded,
    l10n.dhikrRuleLateTitle,
    l10n.dhikrRuleLateBody,
  ),
  InfoRule(
    Icons.all_inclusive_rounded,
    l10n.dhikrRuleAnytimeTitle,
    l10n.dhikrRuleAnytimeBody,
  ),
  InfoRule(
    Icons.notifications_active_rounded,
    l10n.dhikrRuleReminderTitle,
    l10n.dhikrRuleReminderBody,
  ),
  InfoRule(
    Icons.event_busy_rounded,
    l10n.dhikrRulePastTitle,
    l10n.dhikrRulePastBody,
  ),
];
