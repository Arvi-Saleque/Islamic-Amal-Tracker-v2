import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/layout/info_rules_sheet.dart';
import '../domain/amal_challenge.dart';
import 'challenge_detail_screen.dart' show challengeDhikrShortName;

/// The "i" next to the challenge record's headline: every rule of
/// [challenge] in plain words (the owner, 2026-12-07).
Future<void> showChallengeRulesSheet(
  BuildContext context,
  AmalChallenge challenge,
) {
  final l10n = AppLocalizations.of(context);
  return showInfoRulesSheet(
    context,
    title: l10n.challengeRulesTitle,
    intro: l10n.challengeRulesIntro(
      AppTimeFormatter.localizeDigits('${challenge.days}', l10n.localeName),
    ),
    rules: challengeRules(l10n, challenge),
  );
}

/// The rules [showChallengeRulesSheet] shows; the dates and each day's
/// dhikr come from [challenge].
List<InfoRule> challengeRules(AppLocalizations l10n, AmalChallenge challenge) {
  String date(DateTime day) =>
      DateFormat('d MMMM', l10n.localeName).format(day);
  String n(int value) =>
      AppTimeFormatter.localizeDigits('$value', l10n.localeName);
  final daily = [
    for (final dhikr in challenge.dhikr)
      '• ${challengeDhikrShortName(l10n, dhikr.key)}: '
          '${dhikr.anyTime ? l10n.challengePerDay(dhikr.perTime) : l10n.challengePerMorningEvening(dhikr.perTime)}',
  ].join('\n');
  return [
    InfoRule(
      Icons.event_rounded,
      l10n.challengeRuleDatesTitle,
      l10n.challengeRuleDatesBody(
        date(challenge.start),
        date(challenge.lastDay),
        n(challenge.days),
      ),
    ),
    InfoRule(Icons.checklist_rounded, l10n.challengeRuleDailyTitle, daily),
    InfoRule(
      Icons.task_alt_rounded,
      l10n.challengeRuleCompleteTitle,
      l10n.challengeRuleCompleteBody,
    ),
    InfoRule(
      Icons.schedule_rounded,
      l10n.challengeRuleTimesTitle,
      l10n.challengeRuleTimesBody,
    ),
    InfoRule(
      Icons.style_rounded,
      l10n.challengeRuleCardsTitle,
      l10n.challengeRuleCardsBody,
    ),
    InfoRule(
      Icons.leaderboard_rounded,
      l10n.challengeRuleBoardTitle,
      l10n.challengeRuleBoardBody,
    ),
    InfoRule(
      Icons.badge_outlined,
      l10n.challengeRuleNameTitle,
      l10n.challengeRuleNameBody,
    ),
    InfoRule(
      Icons.favorite_border_rounded,
      l10n.challengeRuleHonestyTitle,
      l10n.challengeRuleHonestyBody,
    ),
  ];
}
