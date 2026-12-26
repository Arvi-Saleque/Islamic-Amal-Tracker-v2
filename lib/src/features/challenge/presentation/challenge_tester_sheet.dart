import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../reminders/data/dhikr_interval_service.dart';
import '../data/amal_challenge_service.dart';
import '../data/challenge_server.dart';
import '../domain/amal_challenge.dart';
import 'challenge_tester_preview.dart';

/// The tester account's sheet (see `isChallengeTester`): see the challenge
/// as users will once it runs, change the board (brother / sister) at any
/// time, or start the challenge over. Opened from Settings, shown only to
/// that account (the owner, 2026-12-26: off the Home card); the server
/// (0093) refuses everyone else.
Future<void> showChallengeTesterSheet(
  BuildContext context,
  AmalChallenge challenge,
) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => ChallengeTesterPanel(challenge: challenge),
  );
}

/// The sheet's body.
class ChallengeTesterPanel extends ConsumerStatefulWidget {
  const ChallengeTesterPanel({required this.challenge, super.key});

  final AmalChallenge challenge;

  @override
  ConsumerState<ChallengeTesterPanel> createState() =>
      _ChallengeTesterPanelState();
}

class _ChallengeTesterPanelState extends ConsumerState<ChallengeTesterPanel> {
  bool _busy = false;

  Future<void> _changeGroup(ChallengeGroup group) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      // The server first: it decides which rules the reports use.
      await ref
          .read(challengeServerProvider)
          .join(widget.challenge, group: group);
      await ref
          .read(amalChallengeServiceProvider)
          .changeGroup(l10n, widget.challenge, group);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.challenge2TesterGroupChanged)),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.challenge2TesterFailed)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.challenge2TesterResetTitle),
        content: Text(l10n.challenge2TesterResetBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('challenge-tester-reset-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: context.tokens.dangerColor,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.challenge2TesterResetConfirm),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(challengeServerProvider).resetMine(widget.challenge);
      await ref.read(amalChallengeServiceProvider).resetJoin(widget.challenge);
      // The Durood/Istighfar reminders follow the cards again.
      try {
        await ref.read(dhikrIntervalServiceProvider).pushToNative();
      } catch (_) {}
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.challenge2TesterResetDone)),
      );
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.challenge2TesterFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final group = ref.watch(challengeGroupProvider(widget.challenge.id)).value;
    return SingleChildScrollView(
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
            l10n.challenge2TesterTitle,
            style: text.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.challenge2TesterBody,
            style: text.bodySmall?.copyWith(color: tokens.textMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          _LiveViewSwitch(challenge: widget.challenge),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.challenge2GroupQuestion,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ChallengeGroup>(
              key: const ValueKey('challenge-tester-group'),
              emptySelectionAllowed: true,
              segments: [
                ButtonSegment(
                  value: ChallengeGroup.brother,
                  label: Text(l10n.challenge2Brother),
                ),
                ButtonSegment(
                  value: ChallengeGroup.sister,
                  label: Text(l10n.challenge2Sister),
                ),
              ],
              selected: {?group},
              onSelectionChanged: _busy
                  ? null
                  : (picked) {
                      final next = picked.firstOrNull;
                      if (next != null && next != group) _changeGroup(next);
                    },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          // What shows only while it runs or after it, today (4129).
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              key: const ValueKey('challenge-tester-preview-open'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () =>
                  openChallengeTesterPreview(context, widget.challenge),
              icon: const Icon(Icons.visibility_rounded),
              label: Text(l10n.challenge2PreviewTitle),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('challenge-tester-reset'),
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.dangerColor,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _busy ? null : _reset,
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(l10n.challenge2TesterReset),
            ),
          ),
        ],
      ),
    );
  }
}

/// "See it as users will": the challenge as if it had started today.
class _LiveViewSwitch extends ConsumerWidget {
  const _LiveViewSwitch({required this.challenge});

  final AmalChallenge challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayDateProvider);
    final started = !today.isBefore(challenge.start);
    final on = ref.watch(challengeLiveViewProvider) && !started;
    return Container(
      decoration: BoxDecoration(
        color: tokens.primaryAccent.withValues(alpha: on ? 0.12 : 0.06),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: tokens.primaryAccent.withValues(alpha: on ? 0.5 : 0.25),
        ),
      ),
      child: SwitchListTile(
        key: const ValueKey('challenge-live-view-switch'),
        contentPadding: const EdgeInsets.fromLTRB(14, 6, 10, 6),
        secondary: Icon(
          Icons.phone_android_rounded,
          color: tokens.primaryAccent,
        ),
        title: Text(
          l10n.challenge2LiveViewTitle,
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            started
                ? l10n.challenge2LiveViewStarted
                : l10n.challenge2LiveViewBody,
            style: text.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
        ),
        value: on,
        onChanged: started
            ? null
            : (value) {
                ref.read(challengeLiveViewProvider.notifier).set(value);
                // Straight to Home, where the card now shows day 1.
                if (value) {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.go('/');
                }
              },
      ),
    );
  }
}
