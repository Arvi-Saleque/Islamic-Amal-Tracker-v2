import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../prayer/data/prayer_repository.dart';
import '../../prayer/domain/prayer_gender.dart';
import '../../prayer/presentation/providers/prayer_mutation_controller.dart';
import '../../tracker/data/tracker_repository.dart';
import '../../tracker/presentation/dhikr/providers/dhikr_daily_progress_provider.dart';
import '../../tracker/presentation/dhikr/widgets/dhikr_dashboard.dart';
import '../data/amal_challenge_service.dart';
import '../data/challenge_cards.dart';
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
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                DateFormat('EEEE, d MMMM', l10n.localeName).format(today),
                style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
              ),
              if (points != null) ...[
                const SizedBox(height: AppSpacing.md),
                _PointsBar(points: points),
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
                  miswakItem: extras[challengeMiswakKeys[slot]],
                  duaItem: group == ChallengeGroup.sister
                      ? extras[challengeWaqtDuaKeys[slot]]
                      : null,
                ),
              heading(
                l10n.challenge2SheetMorningEvening,
                Icons.wb_twilight_rounded,
              ),
              if (morningEvening.isNotEmpty)
                DhikrCardList(date: today, itemIds: morningEvening),
              heading(l10n.challenge2SheetAnyTime, Icons.all_inclusive_rounded),
              if (anyTime.isNotEmpty)
                DhikrCardList(date: today, itemIds: anyTime),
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
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('challenge-two-leaderboard'),
                    onPressed: () => openChallengeDetail(context, challenge),
                    icon: const Icon(Icons.leaderboard_rounded),
                    label: Text(l10n.challenge2Leaderboard),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('challenge-two-rules'),
                    onPressed: () => showChallengeTwoRules(context, group),
                    icon: const Icon(Icons.info_outline_rounded),
                    label: Text(l10n.challenge2RulesButton),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PointsBar extends StatelessWidget {
  const _PointsBar({required this.points});

  final int points;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final value = NumberFormat.decimalPattern(l10n.localeName).format(points);
    return Column(
      key: const ValueKey('challenge-two-points'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.challenge2TodayPoints(value),
          style: text.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: points >= 100 ? tokens.successColor : tokens.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: points / 100,
            minHeight: 10,
            color: tokens.primaryAccent,
            backgroundColor: tokens.progressTrack,
          ),
        ),
      ],
    );
  }
}

/// One prayer time: the prayer's two buttons, miswak, and for a sister her
/// dua and dhikr of that time.
class _WaqtRow extends ConsumerWidget {
  const _WaqtRow({
    required this.slot,
    required this.date,
    required this.group,
    required this.miswakItem,
    required this.duaItem,
  });

  final RoutineSlot slot;
  final DateTime date;
  final ChallengeGroup group;
  final TrackerItem? miswakItem;
  final TrackerItem? duaItem;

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
    }

    final prayed = mark != null;
    // A sister's prayer time counts once: prayed OR dua and dhikr.
    final prayerLocked = dua != null && duaDone;
    final duaLocked = dua != null && prayed;
    final complete = (prayed || duaDone) && (miswakDone || miswakItem == null);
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
                if (complete)
                  Icon(Icons.check_circle_rounded, color: tokens.successColor),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (final button in [first, second]) ...[
                  if (button == second) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _BigToggle(
                      key: ValueKey(
                        'challenge-two-${slot.value}-${button.name}',
                      ),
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
            ),
            if (dua != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(child: Divider(color: tokens.borderColor)),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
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
                    : () => ref
                          .read(trackerRepositoryProvider)
                          .setDailyAmalCompletion(
                            trackerItemId: dua.id,
                            date: date,
                            isCompleted: !duaDone,
                          ),
              ),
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
                onTap: () => ref
                    .read(trackerRepositoryProvider)
                    .setDailyAmalCompletion(
                      trackerItemId: miswak.id,
                      date: date,
                      isCompleted: !miswakDone,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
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

    Future<void> set(int next) => ref
        .read(trackerRepositoryProvider)
        .setReadingProgress(
          trackerItemId: item.id,
          date: date,
          readingType: ReadingType.quran,
          completedValue: (next < 0 ? 0 : next).toDouble(),
          unit: ReadingUnit.minutes,
          durationMinutes: next < 0 ? 0 : next,
        );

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
