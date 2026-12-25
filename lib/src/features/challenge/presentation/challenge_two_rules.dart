import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../domain/amal_challenge.dart';
import 'challenge_detail_screen.dart';

/// Challenge 2's rules in a sheet (the "i" button): a tab for brothers
/// and one for sisters, opening on [group], each with every amal, its
/// target and points and the detailed rules (the plan's i sheet).
Future<void> showChallengeTwoRules(BuildContext context, ChallengeGroup group) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => _ChallengeTwoRulesSheet(initial: group),
  );
}

class _ChallengeTwoRulesSheet extends StatefulWidget {
  const _ChallengeTwoRulesSheet({required this.initial});

  final ChallengeGroup initial;

  @override
  State<_ChallengeTwoRulesSheet> createState() =>
      _ChallengeTwoRulesSheetState();
}

class _ChallengeTwoRulesSheetState extends State<_ChallengeTwoRulesSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 2,
    vsync: this,
    initialIndex: widget.initial == ChallengeGroup.sister ? 1 : 0,
  )..addListener(() => setState(() {}));

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final group = _tabs.index == 1
        ? ChallengeGroup.sister
        : ChallengeGroup.brother;
    return SingleChildScrollView(
      key: const ValueKey('challenge-two-rules-sheet'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.challenge2Title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TabBar(
            controller: _tabs,
            labelColor: tokens.primaryAccent,
            unselectedLabelColor: tokens.textSecondary,
            indicatorColor: tokens.primaryAccent,
            tabs: [
              Tab(
                key: const ValueKey('challenge-two-rules-tab-brother'),
                text: l10n.challenge2Brother,
              ),
              Tab(
                key: const ValueKey('challenge-two-rules-tab-sister'),
                text: l10n.challenge2Sister,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ChallengeTwoRulesList(group: group, detailed: true),
        ],
      ),
    );
  }
}

/// One line per part, with its points: everyone's part, then the group's.
class ChallengeTwoRulesList extends StatelessWidget {
  const ChallengeTwoRulesList({
    required this.group,
    this.detailed = false,
    this.statusOf,
    super.key,
  });

  final ChallengeGroup group;

  /// The i sheet: the group's own rules, partial points, the morning and
  /// evening times, under the list.
  final bool detailed;

  /// The join page: whether the app already has what counts a part (true:
  /// "আগে থেকেই আছে", false: "যোগ হবে", null: nothing shown).
  final bool? Function(ChallengePart part)? statusOf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final digits = NumberFormat.decimalPattern(l10n.localeName);
    final parts = amalChallenge2.partsOf(group);
    const common = {
      'astaghfirullah',
      'durood_shareef',
      'three_quls',
      'allahumma_ajirni',
      'bismillahilladhi',
      'hasbiyallahu',
      'miswak',
    };

    String lineOf(ChallengePart part) {
      final dhikr = amalChallenge2.dhikr
          .where((dhikr) => dhikr.key == part.key)
          .firstOrNull;
      if (dhikr != null) {
        final name = challengeDhikrShortName(l10n, dhikr.key);
        final count = digits.format(dhikr.perTime);
        return dhikr.anyTime
            ? l10n.challenge2PartAnyTime(name, count)
            : l10n.challenge2PartMorningEvening(name, count);
      }
      return switch (part.key) {
        'miswak' => l10n.challenge2PartMiswak,
        'fard' => l10n.challenge2PartFard,
        'jamaat' => l10n.challenge2PartJamaat,
        'waqt' => l10n.challenge2PartWaqt,
        challengeQuranKey when group == ChallengeGroup.sister =>
          l10n.challenge2PartQuranSister,
        _ => l10n.challenge2PartQuranBrother,
      };
    }

    Widget row(ChallengePart part) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.check_circle_outline_rounded,
              size: 18,
              color: tokens.primaryAccent,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lineOf(part),
                  style: text.bodyMedium?.copyWith(color: tokens.textPrimary),
                ),
                if (statusOf?.call(part) case final present?)
                  Text(
                    present ? l10n.challengeItemPresent : l10n.challengeItemAdd,
                    key: ValueKey(
                      'challenge-two-join-${part.key}-'
                      '${present ? 'present' : 'add'}',
                    ),
                    style: text.labelMedium?.copyWith(
                      color: present
                          ? tokens.successColor
                          : tokens.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            l10n.challenge2Points(digits.format(part.points)),
            style: text.labelLarge?.copyWith(
              color: tokens.primaryAccent,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );

    Widget title(String value) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
      child: Text(
        value,
        style: text.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: tokens.textPrimary,
        ),
      ),
    );

    Widget note(String value) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Text(
        value,
        style: text.bodySmall?.copyWith(color: tokens.textSecondary),
      ),
    );

    return Column(
      key: ValueKey('challenge-two-rules-${group.value}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title(l10n.challenge2Everyone),
        for (final part in parts)
          if (common.contains(part.key)) row(part),
        title(
          group == ChallengeGroup.brother
              ? l10n.challenge2BrothersPart
              : l10n.challenge2SistersPart,
        ),
        for (final part in parts)
          if (!common.contains(part.key)) row(part),
        if (detailed) ...[
          title(l10n.challenge2RulesHowTitle),
          if (group == ChallengeGroup.brother) ...[
            note(l10n.challenge2RulesBrotherJamaat),
            note(l10n.challenge2RulesBrotherMasbuq),
          ] else ...[
            note(l10n.challenge2RulesSisterWaqt),
            note(l10n.challenge2RulesSisterQuran),
          ],
          note(l10n.challenge2RulesPartial),
          note(l10n.challenge2RulesTimes),
          note(l10n.challenge2RulesOver),
        ],
        const SizedBox(height: AppSpacing.sm),
        note(l10n.challenge2RulesDay),
        note(l10n.challenge2RulesRank),
        note(l10n.challenge2RulesLate),
        note(l10n.challenge2RulesPrivacy),
      ],
    );
  }
}
