import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../settings/presentation/help_contact_page.dart';
import '../../settings/presentation/settings_detail_pages.dart';
import 'quick_actions/app_shortcuts.dart';
import 'widgets/home_quick_actions_row.dart';

/// One coloured group of the More page.
class MoreGroup {
  const MoreGroup(this.title, this.color, this.shortcuts);

  final String Function(AppLocalizations) title;
  final Color Function(AppThemeTokens) color;
  final List<AppShortcut> shortcuts;
}

final moreGroups = <MoreGroup>[
  MoreGroup((l10n) => l10n.moreGroupWorship, (t) => t.primaryAccent, const [
    AppShortcut.quran,
    AppShortcut.reading,
    AppShortcut.dua,
    AppShortcut.reflection,
  ]),
  MoreGroup((l10n) => l10n.moreGroupDay, (t) => t.amal, const [
    AppShortcut.routine,
    AppShortcut.reminders,
    AppShortcut.durood,
  ]),
  MoreGroup((l10n) => l10n.moreGroupProgress, (t) => t.secondaryAccent, const [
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
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return PremiumPageScaffold(
      header: PremiumScreenHeader(
        title: l10n.more,
        subtitle: l10n.morePageSubtitle,
        icon: Icons.grid_view_rounded,
        accent: tokens.primaryAccent,
      ),
      children: [
        const _ProfileCard(),
        for (final group in moreGroups) ...[
          const SizedBox(height: AppSpacing.md),
          _GroupCard(group: group),
        ],
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.go('/settings'),
                icon: const Icon(Icons.settings_rounded),
                label: Text(
                  l10n.settings,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                  minimumSize: const Size.fromHeight(48),
                  textStyle: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const HowToUsePage()),
                ),
                icon: const Icon(Icons.help_outline_rounded),
                label: Text(
                  l10n.settingsHowToUseTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                  minimumSize: const Size.fromHeight(48),
                  textStyle: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProfileCard extends ConsumerWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final auth = ref.watch(authNotifierProvider);
    final name = auth is AuthAuthenticated
        ? (auth.user.displayName ?? auth.user.email)
        : null;
    final letter = (name ?? '').trim().characters.firstOrNull?.toUpperCase();
    final onAccent = Theme.of(context).colorScheme.onPrimary;

    return PremiumCard(
      accent: tokens.primaryAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const ProfileDetailPage()),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: tokens.primaryAccent,
            child: letter == null
                ? Icon(Icons.person_rounded, color: onAccent)
                : Text(
                    letter,
                    style: textTheme.titleLarge?.copyWith(
                      color: onAccent,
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
                    color: tokens.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final MoreGroup group;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final color = group.color(tokens);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          color.withValues(alpha: 0.07),
          tokens.cardBackground,
        ),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                group.title(l10n),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ShortcutCircleGrid(shortcuts: group.shortcuts, columns: 3),
        ],
      ),
    );
  }
}
