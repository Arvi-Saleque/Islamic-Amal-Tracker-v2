import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';

class HomeContinueTodayCard extends ConsumerWidget {
  const HomeContinueTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final prayer = ref.watch(homePrayerSummaryProvider).asData?.value;
    final prayerHero = ref.watch(homePrayerHeroProvider);
    final amal = ref.watch(homeAmalSummaryProvider).asData?.value;
    final dhikr = ref.watch(homeDhikrSummaryProvider).asData?.value;
    final action = _resolveAction(prayer, prayerHero, amal, dhikr, l10n);

    return GestureDetector(
      onTap: () => context.go(action.route),
      child: Container(
        decoration: BoxDecoration(
          color: tokens.homeContinueCardBackground,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: tokens.borderColor),
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: tokens.prayerAccent.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                action.icon,
                color: tokens.prayerAccent,
                size: AppIconSizes.md,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.homeContinueTodayTitle,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.prayerAccent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    action.title,
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    action.subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tokens.prayerAccent,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueAction {
  const _ContinueAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;
}

_ContinueAction _resolveAction(
  HomePrayerSummary? prayer,
  HomePrayerHeroState prayerHero,
  HomeAmalSummary? amal,
  HomeDhikrSummary? dhikr,
  AppLocalizations l10n,
) {
  final prayerItem = _nextPrayerCandidate(prayer, prayerHero);
  if (prayerItem != null) {
    final prayerName = _prayerLabel(prayerItem.name, l10n);
    return _ContinueAction(
      icon: Icons.mosque_outlined,
      title: l10n.homeContinueCompletePrayer(prayerName),
      subtitle: l10n.homeContinuePrayerSubtitle,
      route: '/prayer',
    );
  }

  final amalItem = _nextAmalCandidate(amal);
  if (amalItem != null) {
    return _ContinueAction(
      icon: Icons.checklist_rounded,
      title: amalItem.isPartial
          ? l10n.homeContinueItem(amalItem.name)
          : l10n.homeContinueCompleteItem(amalItem.name),
      subtitle: l10n.homeContinueAmalSubtitle,
      route: '/amal',
    );
  }

  final dhikrItem = _nextDhikrCandidate(dhikr);
  if (dhikrItem != null) {
    return _ContinueAction(
      icon: Icons.repeat_rounded,
      title: l10n.homeContinueItem(dhikrItem.name),
      subtitle: l10n.homeContinueDhikrSubtitle,
      route: '/dhikr',
    );
  }

  return _ContinueAction(
    icon: Icons.check_circle_outline_rounded,
    title: l10n.homeContinueDoneTitle,
    subtitle: l10n.homeContinueDoneSubtitle,
    route: '/',
  );
}

HomePrayerItem? _nextPrayerCandidate(
  HomePrayerSummary? prayer,
  HomePrayerHeroState prayerHero,
) {
  if (prayer == null || prayer.completed >= prayer.total) return null;

  final pending = prayer.prayers.where((item) => item.status == 'pending');
  if (pending.isEmpty) return null;

  final nextPrayerName = prayerHero.nextPrayerName;
  if (nextPrayerName != null) {
    for (final item in pending) {
      if (item.name.toLowerCase() == nextPrayerName.toLowerCase()) {
        return item;
      }
    }
  }

  return pending.first;
}

HomeAmalItem? _nextAmalCandidate(HomeAmalSummary? amal) {
  if (amal == null || amal.completed >= amal.total) return null;
  return amal.topItems.firstOrNull;
}

HomeDhikrItem? _nextDhikrCandidate(HomeDhikrSummary? dhikr) {
  if (dhikr == null || dhikr.allItemsCompleted || dhikr.totalItems == 0) {
    return null;
  }
  return dhikr.topActiveItems.firstOrNull;
}

String _prayerLabel(String name, AppLocalizations l10n) =>
    switch (name.toLowerCase()) {
      'fajr' => l10n.fajr,
      'dhuhr' => l10n.dhuhr,
      'asr' => l10n.asr,
      'maghrib' => l10n.maghrib,
      'isha' => l10n.isha,
      'jumuah' => l10n.jumuah,
      _ => name,
    };
