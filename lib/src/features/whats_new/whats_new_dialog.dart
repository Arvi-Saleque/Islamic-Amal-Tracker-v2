import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';

import '../../core/feature_flags.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/platform/app_platform.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../core/theme/app_tones.dart';
import '../challenge/domain/amal_challenge.dart';
import '../challenge/presentation/amal_challenge_card.dart';
import '../home/presentation/providers/home_date_provider.dart';
import '../home/presentation/quick_actions/shortcut_tiles.dart';
import '../leaderboard/application/leaderboard_providers.dart';
import '../leaderboard/presentation/leaderboard_screen.dart';
import '../prayer/domain/prayer_gender.dart';
import '../strict/presentation/alarm_guard_screen.dart';
import 'whats_new.dart';

/// Shows the "what's new" popup of [whatsNewRelease] and records it as seen
/// on this phone (seen once shown, so a crash never shows it twice).
Future<void> showWhatsNewDialog(BuildContext context) async {
  await markWhatsNewSeen();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => WhatsNewDialog(hostContext: context),
  );
}

/// What 2.3.20 / 2.3.21 bring (the owner, 2026-12-20): the points leaderboard first,
/// with Rijalul Fajr as the highlight, then Trusted Circle, then a short
/// list. Only features that are on in this build are listed. Every colour
/// is a theme token, so it reads the same in all 12 themes.
class WhatsNewDialog extends ConsumerWidget {
  const WhatsNewDialog({required this.hostContext, super.key});

  /// The page under the popup: its buttons open their pages from there,
  /// after the popup has closed.
  final BuildContext hostContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final tones = tokens.tones;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayDateProvider);
    final signedIn = ref.watch(authNotifierProvider) is AuthAuthenticated;
    final gender = ref.watch(leaderboardGenderProvider);
    final leaderboard = ref.watch(leaderboardEnabledProvider);

    void close() => Navigator.of(context).pop();

    void openFromHost(void Function(BuildContext host) open) {
      close();
      if (hostContext.mounted) open(hostContext);
    }

    final also = <(IconData, String)>[
      (Icons.dashboard_customize_rounded, l10n.whatsNewQuickAccess),
      (Icons.insights_rounded, l10n.whatsNewStats),
      if (nextAmalChallengeAnnounced(today))
        (Icons.emoji_events_outlined, nextAmalChallengeText(l10n)),
    ];

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                children: [
                  ToneIconBadge(
                    tone: tones.worship,
                    icon: Icons.auto_awesome_rounded,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.whatsNewTitle,
                          style: text.titleLarge?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l10n.whatsNewSubtitle,
                          style: text.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (leaderboard) ...[
                      _LeaderboardPart(
                        showFajr: gender != PrayerGender.female,
                        signedIn: signedIn,
                        onOpen: () => openFromHost(
                          (host) => signedIn
                              ? openLeaderboard(host)
                              : host.push('/auth/signin'),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (FeatureFlags.partnerFullAccess) ...[
                      _CirclePart(
                        onOpen: () =>
                            openFromHost((host) => host.go('/friend-sharing')),
                      ),
                      const SizedBox(height: 12),
                    ],
                    // The owner (2026-12-20): strict alarm as big as
                    // Trusted Circle, not a line in the list.
                    if (FeatureFlags.strictAlarm &&
                        hasAndroidNativeFeatures) ...[
                      _StrictAlarmPart(
                        onOpen: () => openFromHost(
                          (host) => Navigator.of(host).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AlarmGuardScreen(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      l10n.whatsNewAlsoTitle,
                      style: text.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final (icon, line) in also)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(icon, size: 20, color: tokens.primaryAccent),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                line,
                                style: text.bodyMedium?.copyWith(
                                  color: tokens.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: OutlinedButton(
                key: const ValueKey('whats-new-done'),
                onPressed: close,
                child: Text(l10n.whatsNewDone),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The highlight: the leaderboard, with Rijalul Fajr on the accent itself.
class _LeaderboardPart extends StatelessWidget {
  const _LeaderboardPart({
    required this.showFajr,
    required this.signedIn,
    required this.onOpen,
  });

  /// Rijalul Fajr is a brothers' board: hidden from a sister.
  final bool showFajr;
  final bool signedIn;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.worship;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      key: const ValueKey('whats-new-leaderboard'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tone.tint,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tone.solid, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ToneIconBadge(
                tone: tone,
                icon: Icons.leaderboard_rounded,
                size: 40,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.whatsNewLeaderboardTitle,
                  style: text.titleMedium?.copyWith(
                    color: tone.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _NewBadge(tone: tone),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.whatsNewLeaderboardBody,
            style: text.bodyMedium?.copyWith(color: tone.ink),
          ),
          if (showFajr) ...[
            const SizedBox(height: 12),
            Container(
              key: const ValueKey('whats-new-rijalul-fajr'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tone.solid,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.wb_twilight_rounded,
                    color: tone.onSolid,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.whatsNewFajrTitle,
                          style: text.titleMedium?.copyWith(
                            color: tone.onSolid,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.whatsNewFajrBody,
                          style: text.bodyMedium?.copyWith(color: tone.onSolid),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.whatsNewFajrHint,
                          style: text.bodySmall?.copyWith(color: tone.onSolid),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('whats-new-open-leaderboard'),
            onPressed: onOpen,
            icon: const Icon(Icons.emoji_events_rounded, size: 18),
            label: Text(
              signedIn
                  ? l10n.whatsNewLeaderboardOpen
                  : l10n.challengeSignInToJoin,
            ),
          ),
        ],
      ),
    );
  }
}

/// Trusted Circle's full access.
class _CirclePart extends StatelessWidget {
  const _CirclePart({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.day;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      key: const ValueKey('whats-new-trusted-circle'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tone.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ToneIconBadge(tone: tone, icon: Icons.group_rounded, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.whatsNewCircleTitle,
                  style: text.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.whatsNewCircleBody,
            style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const ValueKey('whats-new-open-circle'),
              onPressed: onOpen,
              icon: const Icon(Icons.chevron_right_rounded, size: 18),
              label: Text(l10n.whatsNewCircleOpen),
            ),
          ),
        ],
      ),
    );
  }
}

/// Strict alarm: a card of its own, like Trusted Circle.
class _StrictAlarmPart extends StatelessWidget {
  const _StrictAlarmPart({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.worship;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      key: const ValueKey('whats-new-strict-alarm'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tone.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ToneIconBadge(tone: tone, icon: Icons.alarm_on_rounded, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.whatsNewStrictAlarmTitle,
                  style: text.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _NewBadge(tone: tone),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.whatsNewStrictAlarmBody,
            style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const ValueKey('whats-new-open-strict-alarm'),
              onPressed: onOpen,
              icon: const Icon(Icons.chevron_right_rounded, size: 18),
              label: Text(l10n.whatsNewStrictAlarmOpen),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewBadge extends StatelessWidget {
  const _NewBadge({required this.tone});

  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tone.solid,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        AppLocalizations.of(context).whatsNewBadge,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: tone.onSolid,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
