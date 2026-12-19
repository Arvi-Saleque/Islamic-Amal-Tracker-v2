import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/app_tones.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../settings/presentation/help_contact_page.dart';
import '../../settings/presentation/settings_detail_pages.dart';
import 'quick_actions/app_shortcuts.dart';
import 'quick_actions/shortcut_tiles.dart';

/// One group of the More page, drawn in its tone.
class MoreGroup {
  const MoreGroup(this.title, this.tone, this.shortcuts);

  final String Function(AppLocalizations) title;
  final AppToneGroup tone;
  final List<AppShortcut> shortcuts;
}

final moreGroups = <MoreGroup>[
  MoreGroup((l10n) => l10n.moreGroupWorship, AppToneGroup.worship, const [
    AppShortcut.reading,
    AppShortcut.dua,
    AppShortcut.reflection,
  ]),
  MoreGroup((l10n) => l10n.moreGroupDay, AppToneGroup.day, const [
    AppShortcut.routine,
    AppShortcut.reminders,
    AppShortcut.durood,
  ]),
  MoreGroup((l10n) => l10n.moreGroupProgress, AppToneGroup.progress, const [
    AppShortcut.stats,
    AppShortcut.friends,
  ]),
];

/// The bottom bar's "আরও" as a full page (was a bottom sheet): the profile,
/// then every other part of the app as circles in coloured groups, then
/// Settings and the guide (the owner, 2026-12-15).
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return PremiumPageScaffold(
      header: const _MoreHeader(),
      children: [
        const _ProfileCard(),
        for (final group in moreGroups) _GroupSection(group: group),
        const SizedBox(height: AppSpacing.xl),
        ToneSurfaceCard(
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Column(
            children: [
              _LinkRow(
                icon: Icons.settings_rounded,
                label: l10n.settings,
                onTap: () => context.go('/settings'),
              ),
              Divider(height: 1, color: context.tokens.dividerColor),
              _LinkRow(
                icon: Icons.help_outline_rounded,
                label: l10n.settingsHowToUseTitle,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const HowToUsePage()),
                ),
              ),
            ],
          ),
        ),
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
        AppSpacing.xs,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.more,
                    style: textTheme.headlineSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  l10n.morePageSubtitle,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A row of the last card: a quiet icon, the name and a chevron.
class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: tokens.cardBackgroundSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tokens.borderColor),
              ),
              child: Icon(icon, size: 20, color: tokens.textSecondary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
          ],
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
          decoration: BoxDecoration(
            gradient: tone.gradient,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: tone.border, spreadRadius: 4),
              BoxShadow(color: tone.tint, spreadRadius: 3),
            ],
          ),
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

/// One group: its title with the count, then its places as tiles, two to
/// a row; with an odd count the first one goes across the whole card.
class _GroupSection extends StatelessWidget {
  const _GroupSection({required this.group});

  final MoreGroup group;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final items = group.shortcuts;
    final wideFirst = items.length.isOdd;
    final pairs = <List<AppShortcut>>[];
    for (var i = wideFirst ? 1 : 0; i < items.length; i += 2) {
      pairs.add(items.sublist(i, (i + 2).clamp(0, items.length)));
    }
    final count = l10n.moreGroupCount(items.length);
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
                count,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textMuted,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        ToneSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wideFirst)
                ShortcutGroupTile(
                  shortcut: items.first,
                  group: group.tone,
                  wide: true,
                ),
              for (final (i, pair) in pairs.indexed) ...[
                if (i > 0 || wideFirst) const SizedBox(height: 10),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (j, shortcut) in pair.indexed) ...[
                        if (j > 0) const SizedBox(width: 10),
                        Expanded(
                          child: ShortcutGroupTile(
                            shortcut: shortcut,
                            group: group.tone,
                          ),
                        ),
                      ],
                      if (pair.length == 1) ...[
                        const SizedBox(width: 10),
                        const Expanded(child: SizedBox.shrink()),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
