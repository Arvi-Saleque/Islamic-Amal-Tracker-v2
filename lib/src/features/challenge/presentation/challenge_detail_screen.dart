import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../data/amal_challenge_service.dart';
import '../data/challenge_handle.dart';
import '../data/challenge_preview.dart';
import '../domain/amal_challenge.dart';
import 'challenge_leaderboard_view.dart';
import 'challenge_rules_sheet.dart';
import 'challenge_two_rules.dart';

/// Opens the 7-day record of [challenge].
Future<void> openChallengeDetail(
  BuildContext context,
  AmalChallenge challenge,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChallengeDetailScreen(challenge: challenge),
    ),
  );
}

/// The whole challenge on one screen (the owner, 2026-12-05): a column per
/// day, a row per dhikr, and a "day complete" row (no prayers in the
/// 7-13 Dec challenge, the owner 2026-12-06), so one
/// screenshot shows every day.
class ChallengeDetailScreen extends ConsumerWidget {
  const ChallengeDetailScreen({super.key, required this.challenge});

  final AmalChallenge challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final today = ref.watch(challengeTodayProvider);
    final handle = ref.watch(challengeHandleProvider).value;
    final days =
        ref.watch(challengeShownDaysProvider(challenge.id)).value ??
        const <ChallengeDay>[];
    final completed = days.where((day) => day.complete).length;
    final joinedChallengeOne =
        challenge.grouped &&
        ref.watch(challengeJoinedProvider(niyamahChallenge.id)).value != null;
    final todayIndex = challenge.indexOf(today);
    final runningDay =
        todayIndex != null &&
            !(days.length > todayIndex && days[todayIndex].complete)
        ? todayIndex + 1
        : null;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(l10n.challengeDetailTitle)),
              // Every rule of the challenge (the owner, 2026-12-07).
              IconButton(
                key: const ValueKey('challenge-rules-info'),
                tooltip: l10n.challengeRulesTooltip,
                onPressed: () => challenge.grouped
                    ? showChallengeTwoRules(
                        context,
                        days.firstOrNull?.group ?? ChallengeGroup.brother,
                      )
                    : showChallengeRulesSheet(context, challenge),
                icon: Icon(
                  Icons.info_outline_rounded,
                  color: tokens.primaryAccent,
                  size: 22,
                ),
              ),
            ],
          ),
          backgroundColor: tokens.pageBackground,
          surfaceTintColor: Colors.transparent,
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.challengeTabMine),
              Tab(text: l10n.challengeTabLeaderboard),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 120),
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  decoration: BoxDecoration(
                    color: tokens.primaryAccent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    border: Border.all(
                      color: tokens.primaryAccent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.emoji_events_outlined,
                            color: tokens.primaryAccent,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              challenge.grouped
                                  ? l10n.challenge2Title
                                  : l10n.challengeNiyamahWeek1,
                              style: text.labelLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (handle != null)
                        Text(
                          handle,
                          style: text.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          l10n.challengeDaysDone(completed, challenge.days),
                          if (runningDay != null)
                            l10n.challengeDayRunning(runningDay),
                        ].join(' · '),
                        style: text.labelMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
                  decoration: BoxDecoration(
                    color: tokens.cardBackground,
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    border: Border.all(color: tokens.borderColor),
                  ),
                  child: _ChallengeGrid(
                    challenge: challenge,
                    days: days,
                    today: today,
                  ),
                ),
                // Challenge 1 stays as history: its record and board open
                // from here for those who joined it (the owner, 2026-12-25).
                if (challenge.grouped && joinedChallengeOne) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const ValueKey('challenge-one-results'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () =>
                        openChallengeDetail(context, niyamahChallenge),
                    icon: const Icon(Icons.history_rounded),
                    label: Text(l10n.challengeOneResults),
                  ),
                ],
              ],
            ),
            ChallengeLeaderboardView(challenge: challenge),
          ],
        ),
      ),
    );
  }
}

/// A cell's look: what it says and in which colour.
typedef _Cell = (String, Color?);

class _ChallengeGrid extends StatelessWidget {
  const _ChallengeGrid({
    required this.challenge,
    required this.days,
    required this.today,
  });

  final AmalChallenge challenge;
  final List<ChallengeDay> days;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final digits = NumberFormat.decimalPattern(l10n.localeName);
    String n(int value) => digits.format(value);

    ChallengeDay? dayAt(int index) => index < days.length ? days[index] : null;
    bool isPast(int index) => challenge.dayAt(index).isBefore(today);

    // ✓ when the day's target is met, otherwise the count so far (0 too).
    _Cell dhikrCell(int index, ChallengeDhikr dhikr) {
      final day = dayAt(index);
      if (day == null) return ('', null);
      if (day.dhikrDone(dhikr)) return ('✓', tokens.successColor);
      final color = isPast(index) ? tokens.dangerColor : tokens.textPrimary;
      return (n(day.countOf(dhikr.key)), color);
    }

    String shortName(ChallengeDhikr dhikr) =>
        challengeDhikrShortName(l10n, dhikr.key);

    final group = days.firstOrNull?.group;
    final otherParts = [
      if (group != null)
        for (final part in challenge.partsOf(group))
          if (!challenge.dhikr.any((dhikr) => dhikr.key == part.key)) part,
    ];
    String partName(ChallengePart part) => switch (part.key) {
      'miswak' => l10n.challengeShortMiswak,
      'fard' => l10n.challengeShortFard,
      'jamaat' => l10n.challengeShortJamaat,
      'waqt' => l10n.challengeShortWaqt,
      _ => l10n.challengeShortQuran,
    };
    _Cell partCell(int index, ChallengePart part) {
      final day = dayAt(index);
      if (day == null) return ('', null);
      if (part.done(day.dhikrCounts)) return ('✓', tokens.successColor);
      final color = isPast(index) ? tokens.dangerColor : tokens.textPrimary;
      return (n(day.countOf(part.key)), color);
    }

    final cellStyle = text.labelMedium?.copyWith(fontWeight: FontWeight.w600);
    final labelStyle = text.bodySmall?.copyWith(color: tokens.textPrimary);
    final mutedStyle = text.labelSmall?.copyWith(color: tokens.textMuted);
    final border = BorderSide(color: tokens.dividerColor, width: 0.5);

    Widget fit(Widget child) => SizedBox(
      height: 28,
      child: Center(
        child: FittedBox(fit: BoxFit.scaleDown, child: child),
      ),
    );

    TableRow row(Widget label, List<Widget> cells, {bool line = true}) =>
        TableRow(
          decoration: line
              ? BoxDecoration(border: Border(bottom: border))
              : null,
          children: [label, ...cells],
        );

    Widget label(String title, [String? target]) => SizedBox(
      height: 28,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(
              text: title,
              style: labelStyle,
              children: [
                if (target != null)
                  TextSpan(text: ' $target', style: mutedStyle),
              ],
            ),
          ),
        ),
      ),
    );

    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 2),
      child: Text(
        title,
        style: text.labelSmall?.copyWith(color: tokens.textSecondary),
      ),
    );

    Widget cell(_Cell value) =>
        fit(Text(value.$1, style: cellStyle?.copyWith(color: value.$2)));

    final columns = List<int>.generate(challenge.days, (index) => index);

    Widget header(int index) {
      final date = challenge.dayAt(index);
      final isToday = date.isAtSameMomentAs(today);
      final future = date.isAfter(today);
      final color = isToday
          ? tokens.primaryAccent
          : (future ? tokens.textMuted : tokens.textPrimary);
      return SizedBox(
        height: 38,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                n(date.day),
                style: text.labelLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                isToday
                    ? l10n.challengeTodayShort
                    : DateFormat('E', l10n.localeName).format(date),
                style: text.labelSmall?.copyWith(color: color, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    Widget dayMark(int index) {
      final day = dayAt(index);
      if (day == null) return const SizedBox(height: 32);
      if (day.complete) {
        return SizedBox(
          height: 32,
          child: Center(
            child: CircleAvatar(
              radius: 11,
              backgroundColor: tokens.successColor,
              child: Icon(
                Icons.check_rounded,
                size: 14,
                color: tokens.textInverse,
              ),
            ),
          ),
        );
      }
      if (!isPast(index)) {
        return fit(
          Text(
            l10n.challengeRunningShort,
            style: mutedStyle?.copyWith(color: tokens.primaryAccent),
          ),
        );
      }
      return SizedBox(
        height: 32,
        child: Center(
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: tokens.dangerColor, width: 1.5),
            ),
            child: Icon(
              Icons.close_rounded,
              size: 13,
              color: tokens.dangerColor,
            ),
          ),
        ),
      );
    }

    final widths = <int, TableColumnWidth>{0: const FixedColumnWidth(96)};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Table(
          columnWidths: widths,
          defaultColumnWidth: const FlexColumnWidth(),
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            row(const SizedBox(), [for (final i in columns) header(i)]),
          ],
        ),
        section(l10n.challengeDhikrTargetHeading),
        Table(
          columnWidths: widths,
          defaultColumnWidth: const FlexColumnWidth(),
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            for (final dhikr in challenge.dhikr)
              row(label(shortName(dhikr), n(dhikr.dayTarget)), [
                for (final i in columns) cell(dhikrCell(i, dhikr)),
              ]),
            // Challenge 2: the prayers, miswak and Quran, then the points.
            for (final part in otherParts)
              row(label(partName(part), n(part.target)), [
                for (final i in columns) cell(partCell(i, part)),
              ]),
            if (challenge.grouped)
              row(label(l10n.challenge2PointsRow, n(100)), [
                for (final i in columns)
                  cell((
                    dayAt(i) == null ? '' : n(dayAt(i)!.points),
                    tokens.textPrimary,
                  )),
              ]),
          ],
        ),
        Container(
          margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: tokens.borderStrongColor)),
          ),
          child: Table(
            columnWidths: widths,
            defaultColumnWidth: const FlexColumnWidth(),
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              row(label(l10n.challengeDayCompleteRow), [
                for (final i in columns) dayMark(i),
              ], line: false),
            ],
          ),
        ),
      ],
    );
  }
}

/// The short name of a challenge dhikr (grid rows, the card's "left today").
String challengeDhikrShortName(AppLocalizations l10n, String key) =>
    switch (key) {
      'astaghfirullah' => l10n.challengeShortIstighfar,
      'durood_shareef' => l10n.challengeShortDurood,
      'three_quls' => l10n.challengeShortThreeQuls,
      'allahumma_ajirni' => l10n.challengeShortAjirni,
      'bismillahilladhi' => l10n.challengeShortBismillah,
      'hasbiyallahu' => l10n.challengeShortHasbiyallah,
      _ => key,
    };
