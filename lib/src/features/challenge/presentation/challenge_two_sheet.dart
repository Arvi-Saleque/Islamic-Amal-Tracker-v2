import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../prayer/data/excused_period_service.dart';
import '../../prayer/data/prayer_repository.dart';
import '../../prayer/data/prayer_time_service.dart';
import '../../prayer/domain/prayer_gender.dart';
import '../../prayer/presentation/providers/prayer_mutation_controller.dart';
import '../../tracker/data/tracker_repository.dart';
import '../../tracker/presentation/dhikr/providers/dhikr_daily_progress_provider.dart';
import '../../tracker/presentation/dhikr/widgets/dhikr_dashboard.dart';
import '../data/amal_challenge_service.dart';
import '../data/challenge_cards.dart';
import '../data/challenge_waqt_now.dart';
import '../domain/amal_challenge.dart';
import 'challenge_community_card.dart';
import 'challenge_detail_screen.dart';
import 'challenge_two_rules.dart';

/// Challenge 2's one place to tick a whole day (the owner, 2026-12-24):
/// the five prayer times (prayer, miswak, a sister's dua and dhikr), the
/// morning and evening dhikr, Istighfar and Durood, and the Quran minutes.
/// Every tick goes through the app's own write paths (prayer page, amal
/// page, dhikr cards, reading), so the rest of the app shows it too.
Future<void> showChallengeTwoSheet(
  BuildContext context,
  AmalChallenge challenge,
) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ChallengeTwoSheet(challenge: challenge),
  );
}

final _todayPrayerLogsProvider =
    StreamProvider.family<List<PrayerLog>, DateTime>((ref, date) {
      return ref.watch(prayerRepositoryProvider).watchPrayerLogsForDate(date);
    });

final _todayAmalLogsProvider =
    StreamProvider.family<List<DailyAmalLog>, DateTime>((ref, date) {
      return ref
          .watch(trackerRepositoryProvider)
          .watchDailyAmalLogsForDate(date);
    });

final _todayReadingLogsProvider =
    StreamProvider.family<List<ReadingLog>, DateTime>((ref, date) {
      return ref.watch(trackerRepositoryProvider).watchReadingLogsForDate(date);
    });

class ChallengeTwoSheet extends ConsumerStatefulWidget {
  const ChallengeTwoSheet({required this.challenge, super.key});

  final AmalChallenge challenge;

  @override
  ConsumerState<ChallengeTwoSheet> createState() => _ChallengeTwoSheetState();
}

class _ChallengeTwoSheetState extends ConsumerState<ChallengeTwoSheet> {
  /// Prayer times opened (true) or folded (false) by hand; the rest follow
  /// [challengeWaqtFolded].
  final _opened = <RoutineSlot, bool>{};

  @override
  void initState() {
    super.initState();
    // The day's five prayer rows, as the prayer page makes them.
    final today = ref.read(todayDateProvider);
    final gender = ref.read(challengeGroupProvider(widget.challenge.id)).value;
    Future(() async {
      try {
        await ref
            .read(prayerRepositoryProvider)
            .ensurePrayerLogsForDate(
              today,
              jumuahTrackingEnabled: gender == ChallengeGroup.brother,
            );
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    final challenge = widget.challenge;
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayDateProvider);
    ref.watch(challengeCardTaggerProvider(challenge.id));
    final group =
        ref.watch(challengeGroupProvider(challenge.id)).value ??
        ChallengeGroup.brother;
    final days = ref.watch(challengeDaysProvider(challenge.id)).value;
    final todayDay = days
        ?.where((day) => day.date.isAtSameMomentAs(today))
        .firstOrNull;
    final extras =
        ref.watch(challengeTwoItemsProvider(challenge.id)).value ??
        const <String, TrackerItem>{};
    final progress = ref.watch(dhikrDailyProgressProvider(today)).value;
    final cards = progress == null
        ? const <String, TrackerItem>{}
        : challengeCards(progress.items, challenge);
    final morningEvening = [
      for (final dhikr in challenge.dhikr)
        if (!dhikr.anyTime && cards[dhikr.key] != null) cards[dhikr.key]!.id,
    ];
    final anyTime = [
      for (final dhikr in challenge.dhikr)
        if (dhikr.anyTime && cards[dhikr.key] != null) cards[dhikr.key]!.id,
    ];

    Widget heading(String label, IconData icon) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 20, color: tokens.primaryAccent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );

    final points = todayDay?.points;
    final excused =
        group == ChallengeGroup.sister &&
        ref.watch(prayerExcusedPeriodStartProvider).value != null;
    // The prayer time running now is open, done ones fold to one line and
    // the ones still to come are dimmed (the plan's sheet, 2026-12-24).
    final prayerTimes = ref.watch(prayerTimesProvider(today)).value?.times;
    final clock = ref.watch(minuteTickerProvider);
    final phases = challengeWaqtPhases(
      prayerTimes == null || !DateUtils.isSameDay(clock, today)
          ? null
          : [
              for (final entry in prayerTimes.entries())
                entry.time.hour * 60 + entry.time.minute,
            ],
      clock.hour * 60 + clock.minute,
    );
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.92,
      // Its own messenger, so a card's message shows on the sheet.
      child: ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: ListView(
            key: const PageStorageKey('challenge-two-sheet'),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              Row(
                children: [
                  Icon(
                    Icons.emoji_events_rounded,
                    color: tokens.primaryAccent,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.challenge2TodayButton,
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  // The board and the rules on top (the plan's top row).
                  IconButton(
                    key: const ValueKey('challenge-two-leaderboard'),
                    tooltip: l10n.challenge2Leaderboard,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => openChallengeDetail(context, challenge),
                    icon: Icon(
                      Icons.leaderboard_rounded,
                      color: tokens.primaryAccent,
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('challenge-two-rules'),
                    tooltip: l10n.challenge2RulesButton,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => showChallengeTwoRules(context, group),
                    icon: Icon(
                      Icons.info_outline_rounded,
                      color: tokens.primaryAccent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                DateFormat('EEEE, d MMMM', l10n.localeName).format(today),
                style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
              ),
              // The first time: three lines on how the page works.
              if (ref.watch(challengeIntroSeenProvider(challenge.id)).value ==
                  false) ...[
                const SizedBox(height: AppSpacing.md),
                _IntroCard(challenge: challenge),
              ],
              if (points != null && todayDay != null) ...[
                const SizedBox(height: AppSpacing.md),
                _TodayTop(challenge: challenge, day: todayDay),
              ] else if (today.isBefore(challenge.start)) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.challenge2BeforeStart,
                  style: text.bodyMedium?.copyWith(color: tokens.textMuted),
                ),
              ],
              heading(l10n.challenge2SheetPrayers, Icons.mosque_rounded),
              for (final slot in challengeWaqtSlots)
                _WaqtRow(
                  slot: slot,
                  date: today,
                  group: group,
                  phase: phases[slot] ?? ChallengeWaqtPhase.unknown,
                  excused: excused,
                  opened: _opened[slot],
                  onFold: (open) => setState(() => _opened[slot] = open),
                  miswakItem: extras[challengeMiswakKeys[slot]],
                  duaItem: group == ChallengeGroup.sister
                      ? extras[challengeWaqtDuaKeys[slot]]
                      : null,
                ),
              heading(
                l10n.challenge2SheetMorningEvening,
                Icons.wb_twilight_rounded,
              ),
              if (morningEvening.isNotEmpty) ...[
                _HintLine(
                  icon: Icons.touch_app_rounded,
                  text: l10n.challenge2TapForCounter,
                ),
                DhikrCardList(
                  date: today,
                  itemIds: morningEvening,
                  onOpen: (item) => showChallengeCounter(
                    context,
                    date: today,
                    itemIds: morningEvening,
                    startId: item.id,
                    anyTime: false,
                  ),
                ),
              ],
              heading(l10n.challenge2SheetAnyTime, Icons.all_inclusive_rounded),
              _HintLine(
                key: const ValueKey('challenge-two-hundred-hint'),
                icon: Icons.lightbulb_outline_rounded,
                text: l10n.challenge2HundredPerWaqt,
              ),
              if (anyTime.isNotEmpty) ...[
                _HintLine(
                  icon: Icons.touch_app_rounded,
                  text: l10n.challenge2TapForCounterAnyTime,
                ),
                DhikrCardList(
                  date: today,
                  itemIds: anyTime,
                  onOpen: (item) => showChallengeCounter(
                    context,
                    date: today,
                    itemIds: anyTime,
                    startId: item.id,
                    anyTime: true,
                  ),
                ),
              ],
              heading(l10n.challenge2SheetQuran, Icons.menu_book_rounded),
              if (extras[challengeQuranKey] case final item?)
                _MinutesCard(
                  key: const ValueKey('challenge-two-quran'),
                  item: item,
                  date: today,
                  title: l10n.challenge2QuranRead,
                  goal: 5,
                ),
              if (group == ChallengeGroup.sister)
                if (extras[challengeQuranListenKey] case final item?) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _MinutesCard(
                    key: const ValueKey('challenge-two-listen'),
                    item: item,
                    date: today,
                    title: l10n.challenge2QuranListen,
                    goal: 10,
                  ),
                ],
              heading(l10n.challenge2CommunityTitle, Icons.groups_rounded),
              ChallengeCommunityCard(challenge: challenge),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sheet's top: today's points in a ring ("৬৫", "১০০-এর মধ্যে"), how
/// many goals are left, and at 100 "আলহামদুলিল্লাহ, আজকের দিন পূর্ণ" (no
/// fireworks, so older phones never stall).
class _TodayTop extends StatelessWidget {
  const _TodayTop({required this.challenge, required this.day});

  final AmalChallenge challenge;
  final ChallengeDay day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final digits = NumberFormat.decimalPattern(l10n.localeName);
    final points = day.points.clamp(0, 100);
    final group = day.group;
    final left = group == null
        ? const <ChallengeLeft>[]
        : challengeLeftToday(challenge.partsOf(group), day.dhikrCounts);
    final full = points >= 100 || (group != null && left.isEmpty);
    final color = full ? tokens.successColor : tokens.primaryAccent;
    return Container(
      key: const ValueKey('challenge-two-points'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: full
            ? tokens.successColor.withValues(alpha: 0.08)
            : tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: full ? tokens.successColor : tokens.borderColor,
        ),
      ),
      child: Row(
        children: [
          Semantics(
            label: l10n.challenge2TodayPoints(digits.format(points)),
            child: SizedBox.square(
              dimension: 88,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.square(
                    dimension: 88,
                    child: CircularProgressIndicator(
                      value: points / 100,
                      strokeWidth: 8,
                      strokeCap: StrokeCap.round,
                      color: color,
                      backgroundColor: tokens.progressTrack,
                    ),
                  ),
                  ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          digits.format(points),
                          style: text.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: color,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          l10n.challenge2OutOf100,
                          style: text.labelSmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: full
                ? Row(
                    key: const ValueKey('challenge-two-day-full'),
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: tokens.successColor,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.challenge2DayFull,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: tokens.successColor,
                          ),
                        ),
                      ),
                    ],
                  )
                : Text(
                    l10n.challenge2LeftCount(digits.format(left.length)),
                    key: const ValueKey('challenge-two-left-count'),
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: tokens.textPrimary,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Pure: the one-line suggestion of a prayer time's dua and dhikr (the
/// plan, e.g. at Asr dua for parents and family).
String challengeDuaSuggestion(AppLocalizations l10n, RoutineSlot slot) =>
    switch (slot) {
      RoutineSlot.afterFajr => l10n.challenge2DuaSuggestFajr,
      RoutineSlot.afterDhuhr => l10n.challenge2DuaSuggestDhuhr,
      RoutineSlot.afterAsr => l10n.challenge2DuaSuggestAsr,
      RoutineSlot.afterMaghrib => l10n.challenge2DuaSuggestMaghrib,
      _ => l10n.challenge2DuaSuggestIsha,
    };

/// The sheet before a sister ticks a prayer time's dua and dhikr: a
/// suggestion for that time and "করেছি". True when she pressed it. It
/// names no reason (the plan: no "ছাড়" anywhere on screen).
Future<bool?> showChallengeDuaSuggestion(
  BuildContext context,
  RoutineSlot slot,
) {
  return showAppBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final l10n = AppLocalizations.of(sheetContext);
      final tokens = sheetContext.tokens;
      final text = Theme.of(sheetContext).textTheme;
      final name = switch (slot) {
        RoutineSlot.afterFajr => l10n.fajr,
        RoutineSlot.afterDhuhr => l10n.dhuhr,
        RoutineSlot.afterAsr => l10n.asr,
        RoutineSlot.afterMaghrib => l10n.maghrib,
        _ => l10n.isha,
      };
      return SingleChildScrollView(
        key: const ValueKey('challenge-two-dua-sheet'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.challenge2DuaSheetTitle(name),
              style: text.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: tokens.primaryAccent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(tokens.cardRadius),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.volunteer_activism_rounded,
                    color: tokens.primaryAccent,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      challengeDuaSuggestion(l10n, slot),
                      key: const ValueKey('challenge-two-dua-suggestion'),
                      style: text.bodyLarge?.copyWith(
                        color: tokens.textPrimary,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.challenge2DuaAnyTenMinutes,
              style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              key: const ValueKey('challenge-two-dua-done'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: () => Navigator.of(sheetContext).pop(true),
              icon: const Icon(Icons.check_rounded),
              label: Text(l10n.challenge2DuaDone),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => Navigator.of(sheetContext).pop(false),
              child: Text(l10n.challenge2DuaNotNow),
            ),
          ],
        ),
      );
    },
  );
}

/// The day sheet's first-time intro (the plan): three lines and "বুঝেছি".
class _IntroCard extends ConsumerWidget {
  const _IntroCard({required this.challenge});

  final AmalChallenge challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    Widget line(IconData icon, String value) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: tokens.primaryAccent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              value,
              style: text.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
        ],
      ),
    );
    return Container(
      key: const ValueKey('challenge-two-intro'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.primaryAccent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.primaryAccent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.challenge2IntroTitle,
            style: text.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
            ),
          ),
          line(Icons.touch_app_rounded, l10n.challenge2IntroLine1),
          line(Icons.view_agenda_rounded, l10n.challenge2IntroLine2),
          line(Icons.donut_large_rounded, l10n.challenge2IntroLine3),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.tonal(
              key: const ValueKey('challenge-two-intro-ok'),
              style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
              onPressed: () => ref
                  .read(amalChallengeServiceProvider)
                  .markIntroSeen(challenge),
              child: Text(l10n.challenge2IntroOk),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small line of help under a heading.
class _HintLine extends StatelessWidget {
  const _HintLine({required this.icon, required this.text, super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 18, color: tokens.textSecondary),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// The challenge's big counter over the day sheet (the plan's counter page):
/// the app's tasbih counter for one dhikr of [itemIds], "−১" always, and
/// for Istighfar and Durood ([anyTime]) +10, +33, +100, "লক্ষ্যের পরে: N
/// বেশি" past 500 and the "100 at each prayer time" line. The morning and
/// evening dhikr move on to the next one by themselves once one is full.
Future<void> showChallengeCounter(
  BuildContext context, {
  required DateTime date,
  required List<String> itemIds,
  required String startId,
  required bool anyTime,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final l10n = AppLocalizations.of(sheetContext);
      final tokens = sheetContext.tokens;
      final text = Theme.of(sheetContext).textTheme;
      final digits = NumberFormat.decimalPattern(l10n.localeName);
      return SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.9,
        child: ScaffoldMessenger(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: ListView(
              key: const ValueKey('challenge-two-counter'),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              children: [
                Text(
                  l10n.challenge2CounterTitle,
                  style: text.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                DhikrFocusCounter(
                  date: date,
                  itemIds: itemIds,
                  initialId: startId,
                  quickAmounts: anyTime ? const [10, 33, 100] : const [],
                  advanceOnTarget: !anyTime,
                  footer: !anyTime
                      ? null
                      : (context, item, current, target) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (target > 0 && current >= target)
                              Text(
                                l10n.challenge2GoalReached,
                                key: const ValueKey(
                                  'challenge-two-goal-reached',
                                ),
                                textAlign: TextAlign.center,
                                style: text.titleMedium?.copyWith(
                                  color: tokens.successColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            if (target > 0 && current > target)
                              Text(
                                l10n.challenge2OverTarget(
                                  digits.format(current - target),
                                ),
                                key: const ValueKey('challenge-two-over'),
                                textAlign: TextAlign.center,
                                style: text.bodyLarge?.copyWith(
                                  color: tokens.textSecondary,
                                ),
                              ),
                            const SizedBox(height: AppSpacing.sm),
                            _HintLine(
                              icon: Icons.lightbulb_outline_rounded,
                              text: l10n.challenge2HundredPerWaqt,
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// "দাগ দেওয়া হয়েছে" with "ফেরত নিন" for five seconds after a tap in the
/// sheet (the plan: a mistaken tap is taken back in one press). [undo]
/// puts things back exactly as they were before the tap.
void showChallengeUndo(
  BuildContext context, {
  required bool added,
  required Future<void> Function() undo,
}) {
  final l10n = AppLocalizations.of(context);
  ScaffoldMessenger.maybeOf(context)
    ?..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        key: const ValueKey('challenge-two-undo'),
        content: Text(
          added ? l10n.challenge2UndoSaved : l10n.challenge2UndoRemoved,
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        persist: false,
        action: SnackBarAction(label: l10n.challenge2Undo, onPressed: undo),
      ),
    );
}

T? _byValue<T extends Enum>(
  List<T> values,
  String? value,
  String Function(T) of,
) => values.where((entry) => of(entry) == value).firstOrNull;

/// One prayer time: the prayer's two buttons, miswak, and for a sister her
/// dua and dhikr of that time.
class _WaqtRow extends ConsumerWidget {
  const _WaqtRow({
    required this.slot,
    required this.date,
    required this.group,
    required this.miswakItem,
    required this.duaItem,
    this.phase = ChallengeWaqtPhase.unknown,
    this.opened,
    this.onFold,
    this.excused = false,
  });

  /// A sister's "ছাড়" switch is on: her dua and dhikr button comes first.
  final bool excused;

  final RoutineSlot slot;
  final DateTime date;
  final ChallengeGroup group;
  final TrackerItem? miswakItem;
  final TrackerItem? duaItem;

  /// Against the clock: now (open, "এখন"), still to come (dimmed), or past.
  final ChallengeWaqtPhase phase;

  /// Opened (true) or folded (false) by hand; null follows
  /// [challengeWaqtFolded].
  final bool? opened;
  final ValueChanged<bool>? onFold;

  String _name(AppLocalizations l10n) => switch (slot) {
    RoutineSlot.afterFajr => l10n.fajr,
    RoutineSlot.afterDhuhr => l10n.dhuhr,
    RoutineSlot.afterAsr => l10n.asr,
    RoutineSlot.afterMaghrib => l10n.maghrib,
    _ => l10n.isha,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final prayerName = challengeWaqtPrayerName(slot);
    final log = ref
        .watch(_todayPrayerLogsProvider(date))
        .value
        ?.where((log) => log.prayerName == prayerName)
        .firstOrNull;
    final mark = log == null
        ? null
        : fardMarkOf(
            fardStatus: log.fardStatus,
            punctualityStatus: log.punctualityStatus,
            jamaatStatus: log.jamaatStatus,
          );
    final miswak = miswakItem;
    final miswakDone =
        miswak != null &&
        (ref.watch(_todayAmalLogsProvider(date)).value ?? const []).any(
          (log) => log.trackerItemId == miswak.id && log.isCompleted,
        );
    final dua = duaItem;
    final duaDone =
        dua != null &&
        (ref.watch(_todayAmalLogsProvider(date)).value ?? const []).any(
          (log) => log.trackerItemId == dua.id && log.isCompleted,
        );

    final brother = group == ChallengeGroup.brother;
    final first = brother ? FardMark.jamaah : FardMark.awal;
    final second = brother ? FardMark.awal : FardMark.late;
    bool selected(FardMark button) => switch (button) {
      FardMark.jamaah => mark == FardMark.jamaah,
      FardMark.awal when brother =>
        mark == FardMark.awal || mark == FardMark.late,
      FardMark.awal => mark == FardMark.awal || mark == FardMark.jamaah,
      _ => mark == FardMark.late,
    };
    String label(FardMark button) => switch (button) {
      FardMark.jamaah => l10n.challenge2PrayedJamaat,
      FardMark.awal when brother => l10n.challenge2PrayedAlone,
      FardMark.awal => l10n.challenge2PrayedAwal,
      _ => l10n.challenge2PrayedLate,
    };

    Future<void> markPrayer(FardMark button) async {
      final current = log;
      if (current == null) return;
      final off = selected(button);
      // What "ফেরত নিন" puts back: the prayer's marks before this tap.
      final before = (
        fard:
            _byValue(FardStatus.values, current.fardStatus, (e) => e.value) ??
            FardStatus.notMarked,
        punctuality: _byValue(
          PunctualityStatus.values,
          current.punctualityStatus,
          (e) => e.value,
        ),
        jamaat: _byValue(
          JamaatStatus.values,
          current.jamaatStatus,
          (e) => e.value,
        ),
      );
      final repository = ref.read(prayerRepositoryProvider);
      final statuses = fardMarkStatuses(
        button,
        brother ? PrayerGender.male : PrayerGender.female,
      );
      await ref
          .read(prayerMutationControllerProvider.notifier)
          .runMutation(
            context: context,
            key: '${current.id}_fard',
            action: () => ref
                .read(prayerRepositoryProvider)
                .updateFardStatus(
                  prayerLogId: current.id,
                  enforcePrayerPageEditWindow: true,
                  fardStatus: off ? FardStatus.notMarked : FardStatus.prayed,
                  punctualityStatus: off ? null : statuses.punctuality,
                  jamaatStatus: off ? null : statuses.jamaat,
                ),
          );
      if (!context.mounted) return;
      showChallengeUndo(
        context,
        added: !off,
        undo: () => repository.updateFardStatus(
          prayerLogId: current.id,
          enforcePrayerPageEditWindow: true,
          fardStatus: before.fard,
          punctualityStatus: before.punctuality,
          jamaatStatus: before.jamaat,
        ),
      );
    }

    /// An amal tick (miswak, a sister's dua) on or off, with "ফেরত নিন".
    Future<void> toggleAmal(TrackerItem item, bool done) async {
      final repository = ref.read(trackerRepositoryProvider);
      await repository.setDailyAmalCompletion(
        trackerItemId: item.id,
        date: date,
        isCompleted: !done,
      );
      if (!context.mounted) return;
      showChallengeUndo(
        context,
        added: !done,
        undo: () => repository.setDailyAmalCompletion(
          trackerItemId: item.id,
          date: date,
          isCompleted: done,
        ),
      );
    }

    /// A sister's dua and dhikr: a short sheet with a suggestion for this
    /// time and "করেছি" first (the plan); the tick only on "করেছি".
    Future<void> askDua(TrackerItem item) async {
      final done = await showChallengeDuaSuggestion(context, slot);
      if (done == true && context.mounted) await toggleAmal(item, false);
    }

    final prayed = mark != null;
    // A sister's prayer time counts once: prayed OR dua and dhikr.
    final prayerLocked = dua != null && duaDone;
    final duaLocked = dua != null && prayed;
    final complete = (prayed || duaDone) && (miswakDone || miswakItem == null);
    final folded = challengeWaqtFolded(
      complete: complete,
      phase: phase,
      opened: opened,
    );
    if (folded) {
      // One line, the same for brother and sister: "আসর · হয়ে গেছে ✓"
      // says nothing of prayer or dua (the plan's privacy rule).
      return Card(
        key: ValueKey('challenge-two-waqt-${slot.value}'),
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        color: tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(
            color: complete ? tokens.successColor : tokens.borderColor,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('challenge-two-${slot.value}-folded'),
          onTap: onFold == null ? null : () => onFold!(true),
          child: Semantics(
            button: true,
            label: l10n.challenge2OpenWaqt(_name(l10n)),
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    complete
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: complete ? tokens.successColor : tokens.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      complete
                          ? l10n.challenge2WaqtDoneLine(_name(l10n))
                          : _name(l10n),
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: complete
                            ? tokens.successColor
                            : tokens.textPrimary,
                      ),
                    ),
                  ),
                  Icon(Icons.expand_more_rounded, color: tokens.textSecondary),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final prayerRow = Row(
      children: [
        for (final button in [first, second]) ...[
          if (button == second) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _BigToggle(
              key: ValueKey('challenge-two-${slot.value}-${button.name}'),
              label: label(button),
              selected: selected(button),
              // A sister: prayer OR that time's dua and dhikr, not
              // both (the owner, 2026-12-25). A mark already there
              // can always be taken off.
              onTap: log == null || (prayerLocked && !prayed)
                  ? null
                  : () => markPrayer(button),
            ),
          ),
        ],
      ],
    );
    final duaParts = <Widget>[
      if (dua != null) ...[
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(child: Divider(color: tokens.borderColor)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text(
                l10n.challenge2WaqtOr,
                style: text.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(child: Divider(color: tokens.borderColor)),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        _BigToggle(
          key: ValueKey('challenge-two-${slot.value}-dua'),
          label: l10n.challenge2WaqtDua,
          selected: duaDone,
          icon: Icons.volunteer_activism_rounded,
          onTap: duaLocked && !duaDone
              ? null
              : () => duaDone ? toggleAmal(dua, true) : askDua(dua),
        ),
      ],
    ];
    // While a sister's "ছাড়" switch is on, her dua and dhikr come first,
    // else the prayer (the plan; nothing on screen says why).
    final duaFirst = dua != null && excused;
    final now = phase == ChallengeWaqtPhase.now;
    final card = Card(
      key: ValueKey('challenge-two-waqt-${slot.value}'),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(
          color: complete ? tokens.successColor : tokens.borderColor,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _name(l10n),
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                if (now)
                  Container(
                    key: ValueKey('challenge-two-${slot.value}-now'),
                    margin: const EdgeInsetsDirectional.only(
                      end: AppSpacing.sm,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.primaryAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      l10n.challenge2Now,
                      style: text.labelMedium?.copyWith(
                        color: tokens.primaryAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                if (complete)
                  Icon(Icons.check_circle_rounded, color: tokens.successColor),
                // A done time can be folded again by hand.
                if (complete && onFold != null)
                  IconButton(
                    key: ValueKey('challenge-two-${slot.value}-fold'),
                    tooltip: l10n.challenge2CloseWaqt(_name(l10n)),
                    onPressed: () => onFold!(false),
                    icon: Icon(
                      Icons.expand_less_rounded,
                      color: tokens.textSecondary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (duaFirst) ...[
              ...duaParts.reversed,
              prayerRow,
            ] else ...[
              prayerRow,
              ...duaParts,
            ],
            if (dua != null && (prayed || duaDone)) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.challenge2WaqtOneOnly,
                key: ValueKey('challenge-two-${slot.value}-one-only'),
                style: text.bodySmall?.copyWith(color: tokens.textMuted),
              ),
            ],
            if (miswak != null) ...[
              const SizedBox(height: AppSpacing.sm),
              _BigToggle(
                key: ValueKey('challenge-two-${slot.value}-miswak'),
                label: l10n.challenge2Miswak,
                selected: miswakDone,
                icon: Icons.brush_rounded,
                onTap: () => toggleAmal(miswak, miswakDone),
              ),
            ],
          ],
        ),
      ),
    );
    // A time still to come is dimmed, but can still be marked.
    return phase == ChallengeWaqtPhase.later
        ? Opacity(opacity: 0.6, child: card)
        : card;
  }
}

/// A large on/off button (48 dp or more, for older hands).
class _BigToggle extends StatelessWidget {
  const _BigToggle({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final color = selected ? tokens.primaryAccent : tokens.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: Opacity(
        opacity: onTap == null && !selected ? 0.45 : 1,
        child: Material(
          color: selected
              ? tokens.primaryAccent.withValues(alpha: 0.14)
              : tokens.cardBackgroundSoft,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? tokens.primaryAccent : tokens.borderColor,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : (icon ?? Icons.radio_button_unchecked_rounded),
                    color: color,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      label,
                      style: text.bodyLarge?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: selected
                            ? FontWeight.bold
                            : FontWeight.w500,
                      ),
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
}

/// Quran minutes typed by the user: minus, the minutes, plus, and "the goal
/// is done" in one press. The value is the day's absolute minutes, so a
/// second press never adds twice.
class _MinutesCard extends ConsumerWidget {
  const _MinutesCard({
    required this.item,
    required this.date,
    required this.title,
    required this.goal,
    super.key,
  });

  final TrackerItem item;
  final DateTime date;
  final String title;
  final int goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    var minutes = 0.0;
    for (final log
        in ref.watch(_todayReadingLogsProvider(date)).value ?? const []) {
      if (log.trackerItemId == item.id) minutes += log.completedValue;
    }
    final value = minutes.floor();
    final digits = NumberFormat.decimalPattern(l10n.localeName);

    Future<void> save(int next) => ref
        .read(trackerRepositoryProvider)
        .setReadingProgress(
          trackerItemId: item.id,
          date: date,
          readingType: ReadingType.quran,
          completedValue: (next < 0 ? 0 : next).toDouble(),
          unit: ReadingUnit.minutes,
          durationMinutes: next < 0 ? 0 : next,
        );

    // The day's minutes are saved as a whole, so "ফেরত নিন" saves the
    // minutes shown before the tap.
    Future<void> set(int next) async {
      final before = value;
      await save(next);
      if (!context.mounted) return;
      showChallengeUndo(
        context,
        added: next > before,
        undo: () => save(before),
      );
    }

    final done = value >= goal;
    return Card(
      margin: EdgeInsets.zero,
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(
          color: done ? tokens.successColor : tokens.borderColor,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: text.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: l10n.challenge2LessMinute,
                  constraints: const BoxConstraints(
                    minWidth: 52,
                    minHeight: 52,
                  ),
                  onPressed: value > 0 ? () => set(value - 1) : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                Expanded(
                  child: Text(
                    l10n.challenge2Minutes(digits.format(value)),
                    textAlign: TextAlign.center,
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: done ? tokens.successColor : tokens.textPrimary,
                    ),
                  ),
                ),
                IconButton.outlined(
                  tooltip: l10n.challenge2MoreMinute,
                  constraints: const BoxConstraints(
                    minWidth: 52,
                    minHeight: 52,
                  ),
                  onPressed: () => set(value + 1),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: done ? null : () => set(goal),
                child: Text(l10n.challenge2MinutesDone(digits.format(goal))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
