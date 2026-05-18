import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';

/// Suggests the user's next actionable item based on today's progress.
class HomeContinueTodayCard extends ConsumerWidget {
  const HomeContinueTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final prayerAsync = ref.watch(homePrayerSummaryProvider);
    final amalAsync = ref.watch(homeAmalSummaryProvider);
    final dhikrAsync = ref.watch(homeDhikrSummaryProvider);

    final prayer = prayerAsync.asData?.value;
    final amal = amalAsync.asData?.value;
    final dhikr = dhikrAsync.asData?.value;

    final (icon, title, subtitle, route) = _resolveAction(
      prayer,
      amal,
      dhikr,
      l10n,
    );

    return GestureDetector(
      onTap: () => context.go(route),
      child: Container(
        decoration: BoxDecoration(
          color: tokens.homeContinueCardBackground,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: tokens.borderColor),
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            // Icon circle
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: tokens.prayerAccent.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: tokens.prayerAccent,
                size: AppIconSizes.md,
              ),
            ),
            const SizedBox(width: AppSpacing.md),

            // Text content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Continue Today',
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.prayerAccent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Arrow button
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

// ─── Action resolver ──────────────────────────────────────────────────────────

(IconData, String, String, String) _resolveAction(
  HomePrayerSummary? prayer,
  HomeAmalSummary? amal,
  HomeDhikrSummary? dhikr,
  AppLocalizations l10n,
) {
  // Prayer pending
  if (prayer != null && prayer.completed < prayer.total) {
    final pending = prayer.prayers.where((p) => p.status == 'pending').toList();
    final nextName = pending.isNotEmpty
        ? _prayerLabel(pending.first.name, l10n)
        : l10n.prayer;
    return (
      Icons.mosque_outlined,
      'Complete $nextName prayer',
      'You still have time. Make it count.',
      '/prayer',
    );
  }

  // Amal pending
  if (amal != null && amal.completed < amal.total) {
    return (
      Icons.checklist_rounded,
      l10n.homeOpenDailyAmal,
      'Keep building your daily habits.',
      '/amal',
    );
  }

  // Dhikr pending
  if (dhikr != null && !dhikr.allItemsCompleted && dhikr.totalItems > 0) {
    return (
      Icons.repeat_rounded,
      l10n.homeOpenDhikr,
      'Reconnect with mindful remembrance.',
      '/dhikr',
    );
  }

  // All done
  return (
    Icons.check_circle_outline_rounded,
    l10n.homeAllPrayersCompleted,
    'MashaAllah — keep the momentum going!',
    '/',
  );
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
