import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../reminders/data/dhikr_interval_service.dart';
import '../data/amal_challenge_service.dart';
import '../data/challenge_preview.dart';
import '../domain/amal_challenge.dart';

/// Opens the end screen of [challenge] (which amal to keep).
Future<void> openChallengeHabits(
  BuildContext context,
  AmalChallenge challenge, {
  bool preview = false,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) =>
          ChallengeHabitsScreen(challenge: challenge, preview: preview),
    ),
  );
}

/// At app start, the day after challenge 2 ends: the end screen opens by
/// itself once for a user who joined and has not answered (closing it
/// counts as "later"; the Home card still offers it). Returns whether it
/// opened.
Future<bool> maybeShowChallengeHabits(
  BuildContext context,
  WidgetRef ref,
) async {
  if (kChallengePreview) return false;
  final today = ref.read(challengeTodayProvider);
  final challenge = currentAmalChallenge(today);
  if (challenge == null || !challengeHabitsWindow(challenge, today)) {
    return false;
  }
  if (ref.read(authNotifierProvider) is! AuthAuthenticated) return false;
  try {
    final joined = await ref.read(challengeJoinedProvider(challenge.id).future);
    if (joined == null) return false;
    final group = await ref.read(challengeGroupProvider(challenge.id).future);
    if (group == null) return false;
    final answer = await ref.read(
      challengeHabitsStateProvider(challenge.id).future,
    );
    if (answer != null) return false;
  } catch (_) {
    return false;
  }
  if (!context.mounted) return false;
  await openChallengeHabits(context, challenge);
  return true;
}

/// "চ্যালেঞ্জ শেষে অভ্যাস ধরে রাখা" (the owner, 2026-12-25): the journey is
/// over, which amal to keep doing; "আমার দৈনিক রুটিনে রাখুন" keeps the
/// ticked ones ([AmalChallengeHabits.keepHabits]).
class ChallengeHabitsScreen extends ConsumerStatefulWidget {
  const ChallengeHabitsScreen({
    required this.challenge,
    this.preview = false,
    super.key,
  });

  final AmalChallenge challenge;

  /// The tester's look before the end: nothing is saved or changed.
  final bool preview;

  @override
  ConsumerState<ChallengeHabitsScreen> createState() =>
      _ChallengeHabitsScreenState();
}

class _ChallengeHabitsScreenState extends ConsumerState<ChallengeHabitsScreen> {
  /// Every amal starts ticked (the owner's sketch).
  Set<ChallengeHabit>? _keep;
  bool _saving = false;
  bool _saved = false;

  Future<void> _later() async {
    if (_saved || widget.preview) return;
    try {
      await ref
          .read(amalChallengeServiceProvider)
          .putHabitsOff(widget.challenge);
    } catch (_) {}
  }

  Future<void> _save(ChallengeGroup group, Set<ChallengeHabit> keep) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (widget.preview) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.challenge2PreviewNothingSaved)),
      );
      if (navigator.canPop()) navigator.pop();
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(amalChallengeServiceProvider)
          .keepHabits(l10n, widget.challenge, group, keep);
      _saved = true;
      try {
        await ref.read(dhikrIntervalServiceProvider).pushToNative();
      } catch (_) {}
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.challenge2HabitsSaved)),
      );
      if (navigator.canPop()) navigator.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.challenge2HabitsFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final challenge = widget.challenge;
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final group = ref.watch(challengeGroupProvider(challenge.id)).value;
    final days =
        ref.watch(challengeShownDaysProvider(challenge.id)).value ??
        const <ChallengeDay>[];
    final completed = days.where((day) => day.complete).length;
    final habits = group == null
        ? const <ChallengeHabit>[]
        : challengeHabitsFor(group);
    final keep = _keep ??= {...habits};

    String title(ChallengeHabit habit) => switch (habit) {
      ChallengeHabit.istighfar => l10n.challenge2HabitIstighfar,
      ChallengeHabit.durood => l10n.challenge2HabitDurood,
      ChallengeHabit.morningEvening => l10n.challenge2HabitMorningEvening,
      ChallengeHabit.quran => l10n.challenge2HabitQuran,
      ChallengeHabit.miswak => l10n.challenge2HabitMiswak,
      ChallengeHabit.waqtDua => l10n.challenge2HabitWaqtDua,
    };
    String note(ChallengeHabit habit) => switch (habit) {
      ChallengeHabit.istighfar => l10n.challenge2HabitIstighfarNote,
      ChallengeHabit.durood => l10n.challenge2HabitDuroodNote,
      ChallengeHabit.morningEvening => l10n.challenge2HabitMorningEveningNote,
      ChallengeHabit.quran => l10n.challenge2HabitQuranNote,
      ChallengeHabit.miswak => l10n.challenge2HabitMiswakNote,
      ChallengeHabit.waqtDua => l10n.challenge2HabitWaqtDuaNote,
    };

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _later();
      },
      child: Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(
          backgroundColor: tokens.pageBackground,
          surfaceTintColor: Colors.transparent,
          title: Text(l10n.challenge2Title),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              Icon(
                Icons.emoji_events_rounded,
                size: 56,
                color: tokens.primaryAccent,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.challenge2HabitsTitle,
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.challengeDaysDone(completed, challenge.days),
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(color: tokens.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.challenge2HabitsQuestion,
                style: text.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final habit in habits)
                Card(
                  key: ValueKey('challenge-habit-${habit.name}'),
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  color: tokens.cardBackground,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    side: BorderSide(
                      color: keep.contains(habit)
                          ? tokens.primaryAccent
                          : tokens.borderColor,
                    ),
                  ),
                  child: CheckboxListTile(
                    value: keep.contains(habit),
                    onChanged: _saving
                        ? null
                        : (value) => setState(() {
                            if (value ?? false) {
                              keep.add(habit);
                            } else {
                              keep.remove(habit);
                            }
                          }),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    title: Text(
                      title(habit),
                      style: text.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      note(habit),
                      style: text.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.challenge2HabitsNote,
                style: text.bodyMedium?.copyWith(color: tokens.textMuted),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const ValueKey('challenge-habits-keep'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: group == null || _saving
                    ? null
                    : () => _save(group, {...keep}),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(l10n.challenge2HabitsKeepButton),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                key: const ValueKey('challenge-habits-later'),
                onPressed: _saving
                    ? null
                    : () => Navigator.of(context).maybePop(),
                child: Text(l10n.challenge2HabitsLater),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
