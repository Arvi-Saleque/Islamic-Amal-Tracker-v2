import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/app_tones.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../leaderboard/presentation/leaderboard_screen.dart';
import '../../leaderboard/presentation/more_leaderboard_pill.dart';
import '../../partner_sharing/presentation/providers/partner_sharing_controller.dart';
import '../../settings/presentation/help_contact_page.dart';
import '../../settings/presentation/settings_detail_pages.dart';
import 'quick_actions/app_shortcuts.dart';
import 'quick_actions/dhikr_reminder_home_card.dart';
import 'quick_actions/shortcut_tiles.dart';

/// One group of the More page, drawn in its tone.
class MoreGroup {
  const MoreGroup(this.title, this.tone, this.shortcuts);

  final String Function(AppLocalizations) title;
  final AppToneGroup tone;
  final List<AppShortcut> shortcuts;
}

/// The two groups of square tiles (the owner's design, 2026-12-20). Stats
/// is the progress card's ring, Durood & Istighfar and the friends have
/// rows of their own, Settings is the header's gear.
final moreGroups = <MoreGroup>[
  MoreGroup((l10n) => l10n.moreGroupWorship, AppToneGroup.worship, const [
    AppShortcut.reading,
    AppShortcut.dua,
    AppShortcut.reflection,
  ]),
  MoreGroup((l10n) => l10n.moreGroupDay, AppToneGroup.day, const [
    AppShortcut.routine,
    AppShortcut.reminders,
    AppShortcut.focus,
  ]),
];

/// The bottom bar's "আরও" as a full page (the owner, 2026-12-15; laid out
/// again 2026-12-20): the profile, "My progress" (the member's own
/// figures), the leaderboard as a row of its own, the groups as square tiles, Durood & Istighfar and the
/// Trusted Circle as rows, and the guide. Every colour is a theme colour.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PremiumPageScaffold(
      header: const _MoreHeader(),
      children: [
        const _ProfileCard(),
        const SizedBox(height: AppSpacing.md),
        const _ProgressCard(),
        const _LeaderboardRow(),
        for (final group in moreGroups) _GroupSection(group: group),
        const SizedBox(height: AppSpacing.md),
        if (AppShortcut.durood.availableHere) ...[
          const _DuroodRow(),
          const SizedBox(height: AppSpacing.md),
        ],
        const _FriendsRow(),
        const SizedBox(height: AppSpacing.md),
        const _HowToUseLink(),
      ],
    );
  }
}

class _MoreHeader extends StatelessWidget {
  const _MoreHeader();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.sm,
        0,
        AppSpacing.lg,
      ),
      child: Row(
        children: [
          ToneIconBadge(
            tone: tokens.tones.worship,
            icon: Icons.grid_view_rounded,
            size: 52,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                l10n.more,
                style: textTheme.headlineSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.settings,
            onPressed: () => context.go('/settings'),
            icon: Icon(Icons.settings_outlined, color: tokens.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// "My progress": the member's own figures only (the owner, 2026-12-20):
/// today's amal as a ring and a pill, both opening Stats, with the app's mosque art faded in the top right corner,
/// the way the page headers use it.
class _ProgressCard extends ConsumerWidget {
  const _ProgressCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final status = watchShortcutStatus(ref, l10n, AppShortcut.stats);
    final progress = status.progress;
    return ToneSurfaceCard(
      radius: 24,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              right: 0,
              width: 230,
              height: 140,
              child: IgnorePointer(
                child: Opacity(
                  opacity: dark ? 0.14 : 0.5,
                  child: ShaderMask(
                    shaderCallback: (rect) => const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Colors.transparent, Colors.black],
                      stops: [0.0, 0.45],
                    ).createShader(rect),
                    blendMode: BlendMode.dstIn,
                    child: ShaderMask(
                      shaderCallback: (rect) => const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.black, Colors.transparent],
                        stops: [0.55, 1.0],
                      ).createShader(rect),
                      blendMode: BlendMode.dstIn,
                      child: Image.asset(
                        'assets/images/home/cover.webp',
                        fit: BoxFit.cover,
                        alignment: const Alignment(1, -0.1),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.moreProgressTitle,
                      style: textTheme.titleLarge?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _TodayRing(progress: progress),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          child: VerticalDivider(
                            width: 1,
                            thickness: 1,
                            color: tokens.dividerColor,
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: MoreProgressPill(
                              key: const ValueKey('more-stats-pill'),
                              icon: Icons.insights_rounded,
                              title: l10n.homeStatsShortcut,
                              value: l10n.moreStatsPillBody,
                              onTap: () => context.go('/stats'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayRing extends StatelessWidget {
  const _TodayRing({required this.progress});

  final double? progress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final value = (progress ?? 0).clamp(0.0, 1.0);
    final percent = progress == null
        ? '…'
        : AppNumberFormatter.localizeDigits(
            '${(value * 100).round()}%',
            l10n.localeName,
          );
    return Semantics(
      button: true,
      label: '${l10n.moreTodayAmal}, $percent, ${l10n.homeStatsShortcut}',
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey('more-today-ring'),
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.go('/stats'),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 104,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.square(
                      dimension: 104,
                      child: CircularProgressIndicator(
                        value: value,
                        strokeWidth: 9,
                        strokeCap: StrokeCap.round,
                        backgroundColor: tokens.progressTrack,
                        valueColor: AlwaysStoppedAnimation(
                          tokens.tones.worship.solid,
                        ),
                      ),
                    ),
                    Text(
                      percent,
                      style: textTheme.headlineMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.moreTodayAmal,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A full-width row card: the badge, a short divider, the name with an
/// optional line under it, and [trailing].
class _RowCard extends StatelessWidget {
  const _RowCard({
    required this.icon,
    required this.title,
    required this.onTap,
    required this.trailing,
    required this.semanticsLabel,
    this.subtitle,
    this.rowKey,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback onTap;
  final String semanticsLabel;
  final Key? rowKey;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: ToneSurfaceCard(
        key: rowKey,
        radius: 22,
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 76),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  children: [
                    ToneIconBadge(tone: tokens.tones.worship, icon: icon),
                    Container(
                      width: 1,
                      height: 30,
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      color: tokens.dividerColor,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: textTheme.titleMedium?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: textTheme.bodyMedium?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    trailing,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The leaderboard as a row of its own under "My progress" (nothing while
/// it is turned off); a tap opens it, and it asks for what is missing.
class _LeaderboardRow extends ConsumerWidget {
  const _LeaderboardRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final line = moreLeaderboardLine(ref, l10n);
    if (line == null) return const SizedBox.shrink();
    final title = l10n.leaderboardTitle;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: _RowCard(
        rowKey: const ValueKey('more-leaderboard-row'),
        icon: Icons.emoji_events_rounded,
        title: title,
        subtitle: line,
        semanticsLabel: '$title, $line',
        onTap: () => openLeaderboard(context),
        trailing: Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
      ),
    );
  }
}

/// Durood & Istighfar: today's count of the reminders' target with a small
/// ring; a tap opens the reminder settings.
class _DuroodRow extends ConsumerWidget {
  const _DuroodRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final today = ref.watch(dhikrReminderTodayProvider);
    final count = today.target > 0
        ? AppNumberFormatter.localizeDigits(
            '${today.count}/${today.target}',
            l10n.localeName,
          )
        : AppNumberFormatter.localizeDigits('${today.count}', l10n.localeName);
    final progress = today.target > 0
        ? (today.count / today.target).clamp(0.0, 1.0)
        : null;
    return _RowCard(
      rowKey: const ValueKey('more-durood-row'),
      icon: AppShortcut.durood.icon,
      title: AppShortcut.durood.label(l10n),
      semanticsLabel:
          '${AppShortcut.durood.label(l10n)}, '
          '${dhikrReminderTodayText(l10n, today)}',
      onTap: () => openShortcut(context, ref, AppShortcut.durood),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            count,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (progress != null) ...[
            const SizedBox(width: 10),
            SizedBox.square(
              dimension: 30,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 4,
                strokeCap: StrokeCap.round,
                backgroundColor: tokens.progressTrack,
                valueColor: AlwaysStoppedAnimation(tokens.tones.day.solid),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The Trusted Circle: how many friends share with the member (read once
/// when the page opens, signed in only); a tap opens the friends page.
class _FriendsRow extends ConsumerStatefulWidget {
  const _FriendsRow();

  @override
  ConsumerState<_FriendsRow> createState() => _FriendsRowState();
}

class _FriendsRowState extends ConsumerState<_FriendsRow> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(authNotifierProvider) is! AuthAuthenticated) return;
      final state = ref.read(partnerSharingControllerProvider);
      if (state.partnerStatus == null && !state.isLoading) {
        ref.read(partnerSharingControllerProvider.notifier).loadStatus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final signedIn = ref.watch(authNotifierProvider) is AuthAuthenticated;
    final friends = signedIn
        ? ref
              .watch(partnerSharingControllerProvider)
              .partnerStatus
              ?.acceptedFriends
              .length
        : null;
    final subtitle = friends != null && friends > 0
        ? l10n.moreFriendsCount(friends)
        : l10n.quickStatusFriends;
    final title = l10n.partnerTrustedCircleTitle;
    return _RowCard(
      rowKey: const ValueKey('more-friends-row'),
      icon: AppShortcut.friends.icon,
      title: title,
      subtitle: subtitle,
      semanticsLabel: '$title, $subtitle',
      onTap: () => openShortcut(context, ref, AppShortcut.friends),
      trailing: Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
    );
  }
}

/// "How to use" as a quiet link under the cards.
class _HowToUseLink extends StatelessWidget {
  const _HowToUseLink();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const HowToUsePage())),
        icon: Icon(Icons.help_outline_rounded, color: tokens.textSecondary),
        label: Text(
          l10n.settingsHowToUseTitle,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
            decorationColor: tokens.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends ConsumerWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final auth = ref.watch(authNotifierProvider);
    final name = auth is AuthAuthenticated
        ? (auth.user.displayName ?? auth.user.email)
        : null;
    final letter = (name ?? '').trim().characters.firstOrNull?.toUpperCase();
    final tone = tokens.tones.worship;

    return ToneSurfaceCard(
      radius: 22,
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ProfileDetailPage()),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: _profileRow(context, tone, name, letter),
          ),
        ),
      ),
    );
  }

  Widget _profileRow(
    BuildContext context,
    AppTone tone,
    String? name,
    String? letter,
  ) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 54,
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: tone.solid, shape: BoxShape.circle),
          child: letter == null
              ? Icon(Icons.person_rounded, color: tone.onSolid, size: 26)
              : Text(
                  letter,
                  style: textTheme.titleLarge?.copyWith(
                    color: tone.onSolid,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name ?? l10n.moreGuestName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                name == null ? l10n.moreGuestHint : l10n.moreProfileHint,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
      ],
    );
  }
}

/// One group: its title with the count, then its places as square tiles,
/// three to a row, each on a card of its own.
class _GroupSection extends StatelessWidget {
  const _GroupSection({required this.group});

  final MoreGroup group;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final items = [
      for (final s in group.shortcuts)
        if (s.availableHere) s,
    ];
    final rows = <List<AppShortcut>>[
      for (var i = 0; i < items.length; i += 3)
        items.sublist(i, (i + 3).clamp(0, items.length)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.xl,
            AppSpacing.xs,
            AppSpacing.sm + 2,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    group.title(l10n),
                    style: textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Text(
                l10n.moreGroupCount(items.length),
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textMuted,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = 0; j < 3; j++) ...[
                  if (j > 0) const SizedBox(width: 10),
                  Expanded(
                    child: j < row.length
                        ? ShortcutSquareTile(
                            shortcut: row[j],
                            group: group.tone,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
