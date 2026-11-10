import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/feature_flags.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../focus/presentation/focus_text.dart';
import '../../strict/presentation/salah_lock_providers.dart';
import '../data/mentor_repository.dart';
import '../domain/mentor.dart';
import '../domain/mentor_unlock_code.dart';
import 'mentor_providers.dart';

/// Phase 6c-2: the hard lock mode and the mentor's unlock code.

/// All seeds of the caller's accepted links (online).
final mentorUnlockSeedsProvider =
    FutureProvider<List<({String linkId, MentorRole role, String seed})>>((
      ref,
    ) async {
      if (ref.watch(mentorUserIdProvider) == null) return const [];
      // Re-read when links change (a new mentor, a removed one).
      await ref.watch(mentorLinksProvider.future);
      return ref.watch(mentorRepositoryProvider).unlockSeeds();
    });

const _seedsKey = 'mentor_unlock_seeds';

/// The student's mentors' seeds kept on this phone, so the hard mode
/// keeps working offline. Empty: hard acts as medium.
final studentMentorSeedsProvider =
    NotifierProvider<StudentMentorSeeds, List<String>>(StudentMentorSeeds.new);

class StudentMentorSeeds extends Notifier<List<String>> {
  @override
  List<String> build() {
    unawaited(_load());
    return const [];
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_seedsKey) ?? const [];
      if (saved.isNotEmpty && state.isEmpty) state = saved;
    } catch (_) {}
  }

  Future<void> replace(List<String> seeds) async {
    state = seeds;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_seedsKey, seeds);
    } catch (_) {}
  }
}

/// Whether the hard mode can be used (a mentor's code is on this phone).
final hardModeAvailableProvider = Provider<bool>((ref) {
  // No hard level while mentors are held back: a saved "hard" acts as
  // medium (StrictDifficulty.effective), so nobody is locked out.
  if (!FeatureFlags.mentor) return false;
  return ref.watch(studentMentorSeedsProvider).isNotEmpty;
});

/// Keeps the phone's seeds equal to the server (app root): fetched when
/// online, cleared on sign-out, handed to the native lock screen.
final mentorSeedSyncProvider = Provider<void>((ref) {
  final api = ref.watch(salahLockApiProvider);
  // Other providers may not change while this one builds: defer.
  if (ref.watch(mentorUserIdProvider) == null) {
    Future.microtask(() {
      ref.read(studentMentorSeedsProvider.notifier).replace(const []);
      api.setMentorUnlockSeeds(const []);
    });
    return;
  }
  ref.listen(mentorUnlockSeedsProvider, (_, next) {
    final rows = next.value;
    if (rows == null || next.isLoading) return;
    final seeds = [
      for (final r in rows)
        if (r.role == MentorRole.student) r.seed,
    ];
    Future.microtask(() {
      ref.read(studentMentorSeedsProvider.notifier).replace(seeds);
      api.setMentorUnlockSeeds(seeds);
    });
  }, fireImmediately: true);
  // The native side gets what is saved even before the server answers.
  ref.listen(studentMentorSeedsProvider, (_, seeds) {
    unawaited(api.setMentorUnlockSeeds(seeds));
  }, fireImmediately: true);
});

/// Leaving the hard mode (lower difficulty or the lock off): a 5-minute
/// wait first, so it is a decision and not a reflex. True when confirmed.
Future<bool> confirmLeaveHardMode(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _LeaveHardDialog(),
    ) ==
    true;

const leaveHardWaitSeconds = 300;

class _LeaveHardDialog extends StatefulWidget {
  const _LeaveHardDialog();

  @override
  State<_LeaveHardDialog> createState() => _LeaveHardDialogState();
}

class _LeaveHardDialogState extends State<_LeaveHardDialog> {
  late final Timer _timer;
  int _left = leaveHardWaitSeconds;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left = (_left - 1).clamp(0, leaveHardWaitSeconds));
      if (_left == 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final waiting = _left > 0;
    return AlertDialog(
      title: Text(l10n.hardLeaveTitle),
      content: Text(
        waiting
            ? l10n.hardLeaveWait(focusClock(l10n, _left))
            : l10n.hardLeaveReady,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.hardLeaveKeep),
        ),
        TextButton(
          onPressed: waiting ? null : () => Navigator.of(context).pop(true),
          child: Text(l10n.hardLeaveConfirm),
        ),
      ],
    );
  }
}

/// Mentor: the student's current unlock code and when it changes.
class MentorUnlockCodeCard extends ConsumerStatefulWidget {
  const MentorUnlockCodeCard({required this.link, super.key});

  final MentorLink link;

  @override
  ConsumerState<MentorUnlockCodeCard> createState() =>
      _MentorUnlockCodeCardState();
}

class _MentorUnlockCodeCardState extends ConsumerState<MentorUnlockCodeCard> {
  Timer? _tick;
  bool _shown = false;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _show() {
    setState(() => _shown = true);
    _tick ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final rows = ref.watch(mentorUnlockSeedsProvider);
    final seed = rows.value
        ?.where(
          (r) => r.linkId == widget.link.id && r.role == MentorRole.mentor,
        )
        .firstOrNull
        ?.seed;
    final now = DateTime.now();
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.key_rounded, color: tokens.primaryAccent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.hardCodeTitle,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!_shown)
                TextButton(
                  onPressed: seed == null ? null : _show,
                  child: Text(l10n.hardCodeShow),
                ),
            ],
          ),
          if (rows.hasError)
            Text(
              mentorErrorTextFor(l10n, rows.error!),
              style: textTheme.bodySmall,
            )
          else if (_shown && seed != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              focusDigits(l10n, () {
                final code = mentorUnlockCode(seed, mentorCodeStep(now));
                return '${code.substring(0, 3)} ${code.substring(3)}';
              }()),
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium?.copyWith(
                color: tokens.primaryAccent,
                fontWeight: FontWeight.w800,
                letterSpacing: 4,
              ),
            ),
            Text(
              l10n.hardCodeChangesIn(
                focusClock(l10n, mentorCodeSecondsLeft(now)),
              ),
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.hardCodeHint,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Error text without importing the mentor page (avoids a widget cycle).
String mentorErrorTextFor(AppLocalizations l10n, Object error) =>
    switch (error is MentorException ? error.reason : MentorFailure.failed) {
      MentorFailure.notSignedIn => l10n.mentorNeedSignIn,
      MentorFailure.noInternet => l10n.mentorNoInternet,
      MentorFailure.codeNotFound => l10n.mentorCodeNotFound,
      MentorFailure.ownCode => l10n.mentorOwnCode,
      MentorFailure.failed => l10n.mentorFailed,
    };
