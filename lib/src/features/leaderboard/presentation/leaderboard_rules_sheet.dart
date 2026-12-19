import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/layout/info_rules_sheet.dart';
import '../domain/leaderboard_period.dart';

/// Every rule of [board], one row each (the "i" at the top right of a board,
/// the owner 2026-12-19). A brother's board and a sister's board list their
/// own fard rule; neither mentions the other's.
List<InfoRule> leaderboardRules(AppLocalizations l10n, LeaderboardBoard board) {
  final sister = board == LeaderboardBoard.sisters;
  return [
    if (board == LeaderboardBoard.fajr)
      InfoRule(
        Icons.wb_twilight_rounded,
        l10n.leaderboardRuleFajrTitle,
        l10n.leaderboardRuleFajrBody,
      ),
    InfoRule(
      Icons.mosque_rounded,
      l10n.leaderboardRuleFardTitle,
      sister ? l10n.leaderboardRuleFardSister : l10n.leaderboardRuleFardBrother,
    ),
    InfoRule(
      Icons.add_task_rounded,
      l10n.leaderboardRuleSunnahTitle,
      l10n.leaderboardRuleSunnahBody,
    ),
    InfoRule(
      Icons.checklist_rounded,
      l10n.leaderboardRuleAmalTitle,
      l10n.leaderboardRuleAmalBody,
    ),
    InfoRule(
      Icons.radio_button_checked_rounded,
      l10n.leaderboardRuleDhikrTitle,
      l10n.leaderboardRuleDhikrBody,
    ),
    InfoRule(
      Icons.menu_book_rounded,
      l10n.leaderboardRuleQuranTitle,
      l10n.leaderboardRuleQuranBody,
    ),
    InfoRule(
      Icons.favorite_rounded,
      l10n.leaderboardRuleTargetTitle,
      l10n.leaderboardRuleTargetBody,
    ),
    InfoRule(
      Icons.schedule_rounded,
      l10n.leaderboardRuleTimeTitle,
      l10n.leaderboardRuleTimeBody,
    ),
    InfoRule(
      Icons.local_fire_department_rounded,
      l10n.leaderboardRuleWeekTitle,
      l10n.leaderboardRuleWeekBody,
    ),
    InfoRule(
      Icons.workspace_premium_rounded,
      l10n.leaderboardRuleBadgeTitle,
      l10n.leaderboardRuleBadgeBody,
    ),
    if (sister)
      InfoRule(
        Icons.percent_rounded,
        l10n.leaderboardRuleSisterTitle,
        l10n.leaderboardRuleSisterBody,
      ),
    InfoRule(
      Icons.drag_handle_rounded,
      l10n.leaderboardRuleRankTitle,
      l10n.leaderboardRuleRankBody,
    ),
    InfoRule(
      Icons.visibility_off_rounded,
      l10n.leaderboardRulePrivacyTitle,
      l10n.leaderboardRulePrivacyBody,
    ),
    InfoRule(
      Icons.favorite_border_rounded,
      l10n.leaderboardTitle,
      l10n.leaderboardNiyyah,
    ),
  ];
}

Future<void> showLeaderboardRulesSheet(
  BuildContext context,
  LeaderboardBoard board,
) {
  final l10n = AppLocalizations.of(context);
  return showInfoRulesSheet(
    context,
    title: l10n.leaderboardRulesTitle,
    intro: l10n.leaderboardRulesIntro,
    rules: leaderboardRules(l10n, board),
  );
}
