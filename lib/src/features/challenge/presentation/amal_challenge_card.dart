import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_formatter.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../prayer/data/prayer_time_service.dart';
import '../../reminders/data/dhikr_interval_service.dart';
import '../../routine_times/data/routine_amal_set.dart';
import '../../settings/data/settings_repository.dart';
import '../data/amal_challenge_service.dart';
import '../data/challenge_handle.dart';
import '../data/challenge_preview.dart';
import '../data/challenge_server.dart';
import '../domain/amal_challenge.dart';
import 'challenge_detail_screen.dart';
import 'challenge_dhikr_sheet.dart';
import 'challenge_habits_screen.dart';
import 'challenge_remaining_card.dart';
import 'challenge_two_rules.dart';
import 'challenge_two_sheet.dart';
import '../../prayer/data/prayer_gender_service.dart';
import '../../prayer/domain/prayer_gender.dart';

/// Home card of the running amal challenge (Niyamah, 7-13 Dec 2026):
/// sign in, join, then the days and what is left today. Shown from a few
/// days before the start until a week after the end.
class AmalChallengeCard extends ConsumerWidget {
  const AmalChallengeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(challengeTodayProvider);
    final real = currentAmalChallenge(today);
    // The tester's "see it as users will" switch shows it as started today.
    final challenge = real == null
        ? null
        : ref.watch(challengeShownProvider(real.id)) ?? real;
    if (challenge == null) {
      // Between two challenges: only when the next one starts.
      return nextAmalChallengeAnnounced(today)
          ? const _NextChallengeCard()
          : const SizedBox.shrink();
    }
    final auth = ref.watch(authNotifierProvider);
    final user = auth is AuthAuthenticated ? auth.user : null;
    final joined = user == null
        ? null
        : ref.watch(challengeJoinedProvider(challenge.id)).value;

    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final accent = tokens.primaryAccent;

    final children = <Widget>[
      Row(
        children: [
          Icon(Icons.emoji_events_outlined, color: accent, size: 20),
          const SizedBox(width: 8),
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
      const SizedBox(height: 6),
      // The challenge is over: the next one's start first (the owner,
      // 2026-12-20).
      if (today.isAfter(challenge.lastDay) &&
          nextAmalChallengeAnnounced(today)) ...[
        const NextChallengeStartNote(),
        const SizedBox(height: 8),
      ],
    ];

    final startText = l10n.challengeStartsOn(
      DateFormat('d MMMM', l10n.localeName).format(challenge.start),
    );

    if ((user == null || joined == null) && challenge.grouped) {
      final gender = ref.watch(prayerGenderProvider).value;
      children.addAll([
        Text(
          l10n.challenge2Intro,
          style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
        ),
        if (today.isBefore(challenge.start)) const ChallengeCountdown(),
        // Running: which day it is, and that joining is still open.
        if (challenge.indexOf(today) case final index?) ...[
          const SizedBox(height: 6),
          Text(
            l10n.challenge2JoinStillOpen(_digits(l10n, index + 1)),
            key: const ValueKey('challenge-two-still-open'),
            style: text.bodyMedium?.copyWith(
              color: tokens.primaryAccent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 10),
        if (!today.isAfter(challenge.lastDay))
          Row(
            children: [
              OutlinedButton.icon(
                key: const ValueKey('challenge-two-info'),
                onPressed: () => showChallengeTwoRules(
                  context,
                  gender == PrayerGender.female
                      ? ChallengeGroup.sister
                      : ChallengeGroup.brother,
                ),
                icon: const Icon(Icons.info_outline_rounded),
                label: Text(l10n.challenge2RulesButton),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  key: const ValueKey('challenge-two-join'),
                  onPressed: user == null
                      ? () => context.push('/auth/signin')
                      : () => showChallengeJoinSheet(context, challenge),
                  child: Text(
                    user == null
                        ? l10n.challengeSignInToJoin
                        : l10n.challengeJoin,
                  ),
                ),
              ),
            ],
          )
        else
          Text(
            l10n.challengeEndedNote,
            style: text.bodySmall?.copyWith(color: tokens.textMuted),
          ),
      ]);
    } else if (user == null || joined == null) {
      children.addAll([
        Text(
          l10n.challengeIntro,
          style: text.bodySmall?.copyWith(color: tokens.textSecondary),
        ),
        if (today.isBefore(challenge.start)) ...[
          const SizedBox(height: 4),
          Text(
            startText,
            style: text.bodySmall?.copyWith(color: tokens.textMuted),
          ),
        ],
        const SizedBox(height: 8),
        if (!today.isAfter(challenge.lastDay))
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: user == null
                  ? () => context.push('/auth/signin')
                  : () => showChallengeJoinSheet(context, challenge),
              child: Text(
                user == null ? l10n.challengeSignInToJoin : l10n.challengeJoin,
              ),
            ),
          )
        else
          Text(
            l10n.challengeEndedNote,
            style: text.bodySmall?.copyWith(color: tokens.textMuted),
          ),
      ]);
    } else {
      final days =
          ref.watch(challengeShownDaysProvider(challenge.id)).value ??
          const <ChallengeDay>[];
      final handle = ref.watch(challengeHandleProvider).value;
      children.addAll(
        _joinedBody(
          context,
          challenge,
          days,
          today,
          handle,
          startText,
          // Read only after the challenge, when the end screen is offered.
          habitsSaved:
              challengeHabitsWindow(challenge, today) &&
              ref.watch(challengeHabitsStateProvider(challenge.id)).value ==
                  challengeHabitsSaved,
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  List<Widget> _joinedBody(
    BuildContext context,
    AmalChallenge challenge,
    List<ChallengeDay> days,
    DateTime today,
    String? handle,
    String startText, {
    bool habitsSaved = false,
  }) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final completed = days.where((day) => day.complete).length;
    final todayDay = days
        .where((day) => day.date.isAtSameMomentAs(today))
        .firstOrNull;

    final group = todayDay?.group;
    final leftButtonShown =
        todayDay != null &&
        challenge.grouped &&
        !today.isBefore(challenge.start) &&
        group != null &&
        challengeLeftToday(
          challenge.partsOf(group),
          todayDay.dhikrCounts,
        ).isNotEmpty;

    final left = <String>[];
    if (todayDay != null && !challenge.grouped) {
      for (final dhikr in challenge.dhikr) {
        if (todayDay.dhikrDone(dhikr)) continue;
        left.add(
          '${challengeDhikrShortName(l10n, dhikr.key)} '
          '${_digits(l10n, todayDay.countOf(dhikr.key))}/'
          '${_digits(l10n, dhikr.dayTarget)}',
        );
      }
    }

    return [
      Text(
        [l10n.challengeJoined, ?handle].join(' · '),
        style: text.bodySmall?.copyWith(color: tokens.textSecondary),
      ),
      const SizedBox(height: 8),
      ChallengeDayDots(challenge: challenge, days: days, today: today),
      const SizedBox(height: 6),
      if (today.isBefore(challenge.start)) ...[
        Text(
          startText,
          style: text.bodySmall?.copyWith(color: tokens.textMuted),
        ),
        if (challenge.grouped) const ChallengeCountdown(),
      ] else ...[
        Text(
          l10n.challengeDaysDone(completed, challenge.days),
          style: text.labelMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (todayDay != null && challenge.grouped) ...[
          // Today's share, what is left and its own button to the day's
          // sheet (the owner, 2026-12-25); it replaces the points line.
          const SizedBox(height: 8),
          ChallengeRemainingCard(challenge: challenge, day: todayDay),
        ] else if (todayDay != null) ...[
          const SizedBox(height: 4),
          if (left.isEmpty)
            Text(
              l10n.challengeTodayDone,
              style: text.bodySmall?.copyWith(color: tokens.successColor),
            )
          else
            Text(
              '${l10n.challengeTodayLeft}: ${left.join(' · ')}',
              style: text.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
        ] else if (today.isAfter(challenge.lastDay)) ...[
          const SizedBox(height: 4),
          Text(
            l10n.challengeEndedNote,
            style: text.bodySmall?.copyWith(color: tokens.textMuted),
          ),
        ],
      ],
      // Before the start too: the record, leaderboard and rules open from
      // the day of joining (the owner, 2026-12-08). "আজকের জিকির" opens the
      // 6 cards in a sheet until the last day (the owner, 2026-12-11).
      const SizedBox(height: 6),
      Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          // The challenge is over: which amal to keep (the owner,
          // 2026-12-25), until it is answered.
          if (challengeHabitsWindow(challenge, today) && !habitsSaved)
            FilledButton.icon(
              key: const ValueKey('challenge-habits-open'),
              onPressed: () => openChallengeHabits(context, challenge),
              icon: const Icon(Icons.repeat_rounded, size: 18),
              label: Text(l10n.challenge2HabitsOpen),
            ),
          // While the remaining-amal card shows its own button, this one
          // would open the same sheet twice over.
          if (!today.isAfter(challenge.lastDay) && !leftButtonShown)
            FilledButton.icon(
              key: const ValueKey('challenge-today-dhikr'),
              onPressed: () => challenge.grouped
                  ? showChallengeTwoSheet(context, challenge)
                  : showChallengeDhikrSheet(context, challenge),
              icon: const Icon(Icons.touch_app_rounded, size: 18),
              label: Text(
                challenge.grouped
                    ? l10n.challenge2TodayButton
                    : l10n.challengeTodayDhikrButton,
              ),
            ),
          TextButton.icon(
            key: const ValueKey('challenge-see-details'),
            onPressed: () => openChallengeDetail(context, challenge),
            icon: const Icon(Icons.chevron_right_rounded, size: 18),
            label: Text(l10n.challengeSeeDetails),
          ),
        ],
      ),
    ];
  }
}

/// The challenge's days as numbered dots: done, today, missed, to come.
class ChallengeDayDots extends StatelessWidget {
  const ChallengeDayDots({
    super.key,
    required this.challenge,
    required this.days,
    required this.today,
  });

  final AmalChallenge challenge;
  final List<ChallengeDay> days;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        for (var index = 0; index < challenge.days; index++)
          Expanded(
            child: _DayDot(
              label: _digits(l10n, index + 1),
              state: _dayState(challenge, days, index, today),
            ),
          ),
      ],
    );
  }
}

enum _DotState { future, today, done, missed }

_DotState _dayState(
  AmalChallenge challenge,
  List<ChallengeDay> days,
  int index,
  DateTime today,
) {
  final date = challenge.dayAt(index);
  final day = index < days.length ? days[index] : null;
  if (day != null && day.complete) return _DotState.done;
  if (date.isAtSameMomentAs(today)) return _DotState.today;
  if (date.isBefore(today)) return _DotState.missed;
  return _DotState.future;
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.label, required this.state});

  final String label;
  final _DotState state;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final (fill, border, textColor) = switch (state) {
      _DotState.done => (
        tokens.successColor,
        tokens.successColor,
        tokens.textInverse,
      ),
      _DotState.today => (
        Colors.transparent,
        tokens.primaryAccent,
        tokens.primaryAccent,
      ),
      _DotState.missed => (
        tokens.progressTrack,
        tokens.dangerColor,
        tokens.textMuted,
      ),
      _DotState.future => (
        tokens.progressTrack,
        tokens.progressTrack,
        tokens.textMuted,
      ),
    };
    return Center(
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          shape: BoxShape.circle,
          border: Border.all(color: border, width: 1.5),
        ),
        child: state == _DotState.done
            ? Icon(Icons.check_rounded, size: 16, color: textColor)
            : Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
      ),
    );
  }
}

/// "আমল চ্যালেঞ্জ ২ শুরু ১৮ রজব, ২৭ ডিসেম্বর ফজর থেকে, ইনশাআল্লাহ।"
String nextAmalChallengeText(AppLocalizations l10n) {
  final bangla = l10n.localeName.startsWith('bn');
  final month = (bangla
      ? AppDateFormatter.hijriMonthNamesBengali
      : AppDateFormatter
            .hijriMonthNamesEnglish)[nextAmalChallengeHijriMonth - 1];
  final hijri = '${_digits(l10n, nextAmalChallengeHijriDay)} $month';
  final date = DateFormat(
    'd MMMM',
    l10n.localeName,
  ).format(nextAmalChallengeStart);
  return l10n.challengeNextStart(hijri, date);
}

/// The next challenge's start on a soft accent strip.
class NextChallengeStartNote extends StatelessWidget {
  const NextChallengeStartNote({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Container(
      key: const ValueKey('challenge-next-start'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.selectedNavBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.primaryAccent),
      ),
      child: Row(
        children: [
          Icon(Icons.event_rounded, color: tokens.primaryAccent, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              nextAmalChallengeText(l10n),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Home card between two challenges: only the next one's start.
class _NextChallengeCard extends StatelessWidget {
  const _NextChallengeCard();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final accent = tokens.primaryAccent;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.emoji_events_outlined, color: accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.challengeNextTitle,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const NextChallengeStartNote(),
          const ChallengeCountdown(),
        ],
      ),
    );
  }
}

/// Fajr on the next challenge's first day, from the app's own prayer times
/// (null when no prayer location is set up).
final nextChallengeFajrProvider = FutureProvider<DateTime?>((ref) async {
  final start = nextAmalChallengeStart;
  final result = await ref.watch(prayerTimesProvider(start).future);
  if (result == null) return null;
  final fajr = result.times.fajr;
  return DateTime(start.year, start.month, start.day, fajr.hour, fajr.minute);
});

/// Days, hours, minutes and seconds until the next challenge's Fajr; once
/// it has passed, a line to update the app. Nothing without prayer times.
class ChallengeCountdown extends ConsumerStatefulWidget {
  const ChallengeCountdown({super.key, this.clock = DateTime.now});

  final DateTime Function() clock;

  @override
  ConsumerState<ChallengeCountdown> createState() => _ChallengeCountdownState();
}

class _ChallengeCountdownState extends ConsumerState<ChallengeCountdown> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = ref.watch(nextChallengeFajrProvider).value;
    if (start == null) return const SizedBox.shrink();
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final parts = challengeCountdownParts(widget.clock(), start);
    if (parts == null) {
      _ticker?.cancel();
      return Padding(
        key: const ValueKey('challenge-started-update'),
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          l10n.challengeStartedUpdate,
          style: text.bodyMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    final units = [
      (parts.days, l10n.challengeCountdownDays),
      (parts.hours, l10n.challengeCountdownHours),
      (parts.minutes, l10n.challengeCountdownMinutes),
      (parts.seconds, l10n.challengeCountdownSeconds),
    ];
    final label = l10n.challengeCountdownLabel;
    final spoken = units.map((u) => '${_digits(l10n, u.$1)} ${u.$2}');
    return Semantics(
      container: true,
      label: '$label: ${spoken.join(', ')}',
      excludeSemantics: true,
      child: Padding(
        key: const ValueKey('challenge-countdown'),
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: text.labelMedium?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (var i = 0; i < units.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _CountdownBox(
                      value: _twoDigits(l10n, units[i].$1),
                      unit: units[i].$2,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CountdownBox extends StatelessWidget {
  const _CountdownBox({required this.value, required this.unit});

  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.primaryAccent.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: text.titleLarge?.copyWith(
                color: tokens.primaryAccent,
                fontWeight: FontWeight.bold,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              unit,
              style: text.labelSmall?.copyWith(color: tokens.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// "০৫" style: two digits in the app's language.
String _twoDigits(AppLocalizations l10n, int value) =>
    NumberFormat('00', l10n.localeName).format(value);

String _digits(AppLocalizations l10n, int value) =>
    NumberFormat.decimalPattern(l10n.localeName).format(value);

/// The name without its Arabic ("name · Arabic").
String challengeItemShortName(RoutineAmalItem item) =>
    item.title.split(' · ').first;

/// The join sheet: the leaderboard name, what will be added, the consent
/// line and "Join".
Future<void> showChallengeJoinSheet(
  BuildContext context,
  AmalChallenge challenge,
) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ChallengeJoinSheet(challenge: challenge),
  );
}

class _ChallengeJoinSheet extends ConsumerStatefulWidget {
  const _ChallengeJoinSheet({required this.challenge});

  final AmalChallenge challenge;

  @override
  ConsumerState<_ChallengeJoinSheet> createState() =>
      _ChallengeJoinSheetState();
}

class _ChallengeJoinSheetState extends ConsumerState<_ChallengeJoinSheet> {
  Future<Map<String, (RoutineAmalState, TrackerItem?)>>? _states;
  final _handle = TextEditingController();
  bool _handleFilled = false;
  ChallengeHandleProblem? _problem;
  bool _busy = false;

  /// Challenge 2: the board the user picks (preset from the prayer page's
  /// brother / sister answer).
  ChallengeGroup? _group;
  bool _groupMissing = false;

  /// Challenge 2's join page, one question a step (the plan): 0 brother or
  /// sister, 1 the leaderboard name, 2 the group's amal and "যোগ দিন".
  /// Signing in is the step before, on the Home card.
  int _step = 0;
  Future<Map<String, bool>>? _joinStates;

  @override
  void dispose() {
    _handle.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _states ??= ref
        .read(amalChallengeServiceProvider)
        .states(AppLocalizations.of(context), widget.challenge);
  }

  String? _problemText(AppLocalizations l10n) => switch (_problem) {
    null => null,
    ChallengeHandleProblem.empty => l10n.challengeHandleEmpty,
    ChallengeHandleProblem.invalid => l10n.challengeHandleInvalid,
    ChallengeHandleProblem.taken => l10n.challengeHandleTaken,
    ChallengeHandleProblem.offline => l10n.challengeHandleOffline,
  };

  Future<void> _join() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    // Empty or not allowed: say so under the field, nothing is sent.
    final local = checkChallengeHandle(_handle.text);
    if (local != null) {
      setState(() {
        _problem = local;
        if (widget.challenge.grouped) _step = 1;
      });
      return;
    }
    // Challenge 2 opens its day sheet once joined, with the intro.
    final root = Navigator.of(context, rootNavigator: true);
    final group = _group;
    if (widget.challenge.grouped && group == null) {
      setState(() => _groupMissing = true);
      return;
    }
    // The board is final: it was said once more on the first step, before
    // going on (the owner, 2026-12-25).
    if (kChallengePreview) {
      // Video build: a real join on the phone (dhikr items, settings, synced
      // with the account like any other), but nothing goes to the challenge
      // server, so the user is never on the real leaderboard (the owner,
      // 2026-12-06).
      final problem = challengePreviewClaim(_handle.text);
      if (problem != null) {
        setState(() => _problem = problem);
        return;
      }
      await ref
          .read(settingsRepositoryProvider)
          .setSettingValue(
            challengeHandleSettingKey,
            normalizeChallengeHandle(_handle.text),
          );
      await _joinOnPhone(l10n, group);
      // The reminders' plan on the new Istighfar/Durood cards right away.
      unawaited(
        ref
            .read(dhikrIntervalServiceProvider)
            .pushToNative()
            .catchError((Object _) => false),
      );
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.challengeJoined)));
      return;
    }
    setState(() {
      _problem = null;
      _busy = true;
    });
    try {
      final server = ref.read(challengeServerProvider);
      final problem = await server.claim(_handle.text);
      if (problem != null) {
        if (mounted) {
          setState(() {
            _problem = problem;
            _busy = false;
            // The name is on step 2 of the join page.
            if (widget.challenge.grouped) _step = 1;
          });
        }
        return;
      }
      try {
        await server.join(widget.challenge, group: group);
      } catch (_) {
        if (mounted) {
          setState(() {
            _problem = ChallengeHandleProblem.offline;
            _busy = false;
          });
        }
        return;
      }
      await _joinOnPhone(l10n, group);
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.challengeJoined)));
      if (widget.challenge.grouped && root.mounted) {
        unawaited(showChallengeTwoSheet(root.context, widget.challenge));
      }
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(l10n.challengeJoinFailed)));
    }
  }

  Future<bool?> _confirmGroup(AppLocalizations l10n, ChallengeGroup group) {
    final brother = group == ChallengeGroup.brother;
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('challenge-two-confirm-group'),
        title: Text(l10n.challenge2ConfirmGroupTitle),
        content: Text(
          brother
              ? l10n.challenge2ConfirmGroupBrother
              : l10n.challenge2ConfirmGroupSister,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.challenge2ConfirmGroupBack),
          ),
          FilledButton(
            key: const ValueKey('challenge-two-confirm-group-yes'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              brother
                  ? l10n.challenge2ConfirmGroupYesBrother
                  : l10n.challenge2ConfirmGroupYesSister,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _joinOnPhone(
    AppLocalizations l10n,
    ChallengeGroup? group,
  ) async {
    final service = ref.read(amalChallengeServiceProvider);
    final today = ref.read(todayDateProvider);
    if (widget.challenge.grouped && group != null) {
      // Nothing set on the profile: the pick goes there too, so the prayer
      // page and a sister's excused days follow it (the owner, 2026-12-26).
      if (ref.read(prayerGenderProvider).value == null) {
        try {
          await ref
              .read(prayerGenderServiceProvider)
              .save(
                group == ChallengeGroup.sister
                    ? PrayerGender.female
                    : PrayerGender.male,
              );
        } catch (_) {}
      }
      return service.joinWithGroup(l10n, widget.challenge, today, group);
    }
    return service.join(l10n, widget.challenge, today);
  }

  Widget _groupChoice(AppLocalizations l10n) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    // The board follows the profile's ভাই / বোন when it is set (the owner,
    // 2026-12-26): only that one is offered, changed in Settings. With
    // nothing set, the person picks, and the pick goes to the profile.
    final fromProfile = switch (ref.watch(prayerGenderProvider).value) {
      PrayerGender.male => ChallengeGroup.brother,
      PrayerGender.female => ChallengeGroup.sister,
      _ => null,
    };
    if (fromProfile != null) {
      _group = fromProfile;
      _groupMissing = false;
    }

    Widget card(ChallengeGroup group, String label, IconData icon) {
      final selected = _group == group;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: Material(
            color: selected
                ? tokens.primaryAccent.withValues(alpha: 0.14)
                : tokens.cardBackgroundSoft,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              key: ValueKey('challenge-two-group-${group.value}'),
              borderRadius: BorderRadius.circular(16),
              onTap: _busy
                  ? null
                  : () => setState(() {
                      _group = group;
                      _groupMissing = false;
                    }),
              child: Container(
                constraints: const BoxConstraints(minHeight: 96),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? tokens.primaryAccent : tokens.borderColor,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      selected ? Icons.check_circle_rounded : icon,
                      size: 30,
                      color: selected
                          ? tokens.primaryAccent
                          : tokens.textSecondary,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      label,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.challenge2GroupQuestion,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          key: const ValueKey('challenge-two-group'),
          children: [
            if (fromProfile != ChallengeGroup.sister)
              card(
                ChallengeGroup.brother,
                l10n.challenge2Brother,
                Icons.person_rounded,
              ),
            if (fromProfile == null) const SizedBox(width: AppSpacing.md),
            if (fromProfile != ChallengeGroup.brother)
              card(
                ChallengeGroup.sister,
                l10n.challenge2Sister,
                Icons.person_outline_rounded,
              ),
          ],
        ),
        if (fromProfile != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            fromProfile == ChallengeGroup.brother
                ? l10n.challenge2GroupFromProfileBrother
                : l10n.challenge2GroupFromProfileSister,
            key: const ValueKey('challenge-two-group-from-profile'),
            style: text.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
        ] else if (_group != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.challenge2GroupSavedToProfile,
            style: text.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
        ],
        if (_groupMissing) ...[
          const SizedBox(height: 4),
          Text(
            l10n.challenge2NeedGroup,
            style: text.bodySmall?.copyWith(color: tokens.dangerColor),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.challenge2GroupNote,
          style: text.bodySmall?.copyWith(color: tokens.textMuted),
        ),
      ],
    );
  }

  /// Step 1's "পরের ধাপ": the board said once more, then the name.
  Future<void> _afterGroup(AppLocalizations l10n) async {
    final group = _group;
    if (group == null) {
      setState(() => _groupMissing = true);
      return;
    }
    final sure = await _confirmGroup(l10n, group);
    if (sure != true || !mounted) return;
    setState(() => _step = 1);
  }

  /// Step 2's "পরের ধাপ": the name checked on the phone first; whether it
  /// is free is asked at "যোগ দিন", as in challenge 1.
  void _afterName() {
    final local = checkChallengeHandle(_handle.text);
    if (local != null) {
      setState(() => _problem = local);
      return;
    }
    final group = _group;
    setState(() {
      _problem = null;
      _step = 2;
      if (group != null) {
        final states = ref
            .read(amalChallengeServiceProvider)
            .joinStates(AppLocalizations.of(context), widget.challenge, group);
        // The tester's "see it as users will" switch (for a video): the
        // list reads as for someone new, whose amal joining adds. Display
        // only; joining itself still uses the items already there.
        final real = amalChallengeById(widget.challenge.id);
        _joinStates =
            real != null &&
                challengeLiveViewApplies(
                  real,
                  ref.read(todayDateProvider),
                  on: ref.read(challengeLiveViewProvider),
                )
            ? states.then(challengeJoinStatesAsNew)
            : states;
      }
    });
  }

  /// Challenge 2's join page: one question a step, one big button below.
  Widget _groupedBody(AppLocalizations l10n) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final digits = NumberFormat.decimalPattern(l10n.localeName);
    final group = _group;
    Widget bigButton(String label, VoidCallback? onPressed, {Key? key}) =>
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: key,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _busy ? null : onPressed,
            child: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(label),
          ),
        );
    Widget back() => SizedBox(
      width: double.infinity,
      child: TextButton(
        key: const ValueKey('challenge-two-join-back'),
        style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: _busy ? null : () => setState(() => _step -= 1),
        child: Text(l10n.challenge2JoinBack),
      ),
    );

    final body = switch (_step) {
      0 => [
        _groupChoice(l10n),
        const SizedBox(height: AppSpacing.lg),
        bigButton(
          l10n.challenge2JoinNext,
          () => _afterGroup(l10n),
          key: const ValueKey('challenge-two-join-next'),
        ),
      ],
      1 => [
        Text(
          l10n.challenge2JoinNameQuestion,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.challengeJoinBody,
          style: text.bodySmall?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _handle,
          enabled: !_busy,
          maxLength: challengeHandleMaxLength,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: l10n.challengeHandleLabel,
            helperText: l10n.challengeHandleHelper,
            helperMaxLines: 2,
            errorText: _problemText(l10n),
            errorMaxLines: 3,
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) {
            if (_problem != null) setState(() => _problem = null);
          },
          onSubmitted: (_) => _busy ? null : _afterName(),
        ),
        const SizedBox(height: AppSpacing.md),
        bigButton(
          l10n.challenge2JoinNext,
          _afterName,
          key: const ValueKey('challenge-two-join-next'),
        ),
        back(),
      ],
      _ => [
        Text(
          l10n.challenge2JoinAmalQuestion,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        if (group != null)
          FutureBuilder(
            future: _joinStates,
            builder: (context, snapshot) {
              final states = snapshot.data;
              return ChallengeTwoRulesList(
                group: group,
                statusOf: states == null ? null : (part) => states[part.key],
              );
            },
          ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.challengeConsent,
          style: text.bodySmall?.copyWith(color: tokens.textMuted),
        ),
        const SizedBox(height: AppSpacing.md),
        bigButton(
          l10n.challengeJoin,
          _join,
          key: const ValueKey('challenge-two-join-final'),
        ),
        back(),
      ],
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: SingleChildScrollView(
          child: Column(
            key: ValueKey('challenge-two-join-step-$_step'),
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.challengeJoinTitle,
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    l10n.challenge2JoinStep(
                      digits.format(_step + 2),
                      digits.format(4),
                    ),
                    style: text.labelLarge?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (_step + 2) / 4,
                  minHeight: 6,
                  color: tokens.primaryAccent,
                  backgroundColor: tokens.progressTrack,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              ...body,
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final pairs = challengeAmalItems(l10n, widget.challenge);
    final saved = ref.watch(challengeHandleProvider).value;
    if (!_handleFilled && saved != null) {
      _handleFilled = true;
      _handle.text = saved;
    }
    if (widget.challenge.grouped) return _groupedBody(l10n);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.challengeJoinTitle,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.challengeJoinBody,
                style: text.bodySmall?.copyWith(color: tokens.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _handle,
                enabled: !_busy,
                maxLength: challengeHandleMaxLength,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: l10n.challengeHandleLabel,
                  helperText: l10n.challengeHandleHelper,
                  helperMaxLines: 2,
                  errorText: _problemText(l10n),
                  errorMaxLines: 3,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) {
                  if (_problem != null) setState(() => _problem = null);
                },
                onSubmitted: (_) => _busy ? null : _join(),
              ),
              const SizedBox(height: 8),
              FutureBuilder(
                future: _states,
                builder: (context, snapshot) {
                  final states = snapshot.data;
                  return Column(
                    children: [
                      for (final (dhikr, item) in pairs)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(challengeItemShortName(item)),
                          subtitle: Text(
                            dhikr.anyTime
                                ? l10n.challengePerDay(dhikr.perTime)
                                : l10n.challengePerMorningEvening(
                                    dhikr.perTime,
                                  ),
                          ),
                          trailing: states == null
                              ? null
                              : Text(
                                  states[dhikr.key]?.$1 ==
                                          RoutineAmalState.missing
                                      ? l10n.challengeItemAdd
                                      : l10n.challengeItemPresent,
                                  style: text.labelSmall?.copyWith(
                                    color: tokens.textMuted,
                                  ),
                                ),
                        ),
                      for (final item in challengeExtraAmalItems(l10n))
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(challengeItemShortName(item)),
                          subtitle: Text(l10n.challengeAfterFivePrayers),
                          trailing: states == null
                              ? null
                              : Text(
                                  states[item.key]?.$1 ==
                                          RoutineAmalState.missing
                                      ? l10n.challengeItemAdd
                                      : l10n.challengeItemPresent,
                                  style: text.labelSmall?.copyWith(
                                    color: tokens.textMuted,
                                  ),
                                ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              Text(
                l10n.challengeConsent,
                style: text.bodySmall?.copyWith(color: tokens.textMuted),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy ? null : _join,
                  child: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.challengeJoin),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
