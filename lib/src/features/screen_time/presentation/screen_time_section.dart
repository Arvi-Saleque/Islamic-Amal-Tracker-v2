import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../focus/presentation/focus_text.dart';
import '../domain/screen_time_rules.dart';
import 'screen_time_providers.dart';

String _ms(AppLocalizations l10n, int ms) =>
    ms < 60000 ? focusDigits(l10n, 0) : focusDuration(l10n, ms ~/ 1000);

/// "Phone time" on the Time tab (a day): asks for usage access only when
/// the user wants it, then shows time-wasting apps, phone time during focus
/// blocks and prayer times, and unlocks. All of it stays on this phone.
class ScreenTimeSection extends ConsumerStatefulWidget {
  const ScreenTimeSection({required this.day, super.key});

  final DateTime day;

  @override
  ConsumerState<ScreenTimeSection> createState() => _ScreenTimeSectionState();
}

class _ScreenTimeSectionState extends ConsumerState<ScreenTimeSection>
    with WidgetsBindingObserver {
  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the settings page: read the permission and numbers again.
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(screenTimeAccessProvider);
      ref.invalidate(screenTimeSummaryProvider(widget.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const SizedBox.shrink();
    }
    final access = ref.watch(screenTimeAccessProvider).value;
    final hidden = ref.watch(screenTimeCardHiddenProvider);

    if (access == null) return const SizedBox.shrink();
    if (!access) {
      if (hidden) {
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () =>
                ref.read(screenTimeCardHiddenProvider.notifier).show(),
            icon: const Icon(Icons.phone_android_rounded, size: 18),
            label: Text(l10n.screenTimeShowCard),
          ),
        );
      }
      return PremiumCard(
        accent: tokens.primaryAccent,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.phone_android_rounded, color: tokens.primaryAccent),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.screenTimeAskTitle,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.screenTimeAskBody,
              style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                PremiumPillButton(
                  label: l10n.screenTimeAllow,
                  leadingIcon: Icons.settings_rounded,
                  accentColor: tokens.primaryAccent,
                  onPressed: () => ref
                      .read(screenTimeApiProvider)
                      .openUsageAccessSettings(),
                ),
                const SizedBox(width: AppSpacing.sm),
                TextButton(
                  onPressed: () =>
                      ref.read(screenTimeCardHiddenProvider.notifier).hide(),
                  child: Text(l10n.screenTimeNotNeeded),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final summary = ref.watch(screenTimeSummaryProvider(widget.day)).value;
    if (summary == null) {
      return PremiumLoadingCard(accentColor: tokens.primaryAccent);
    }
    final overrides = ref.watch(appKindOverridesProvider);
    // Apps used for less than a minute are left out of the list.
    final used = summary.topApps.where((a) => a.ms >= 60000).toList();
    final apps = _showAll ? used : used.take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: PremiumStatTile(
                icon: Icons.hourglass_bottom_rounded,
                title: l10n.screenTimeWaste,
                value: _ms(l10n, summary.wasteMs),
                subtitle: summary.topWaste.isEmpty
                    ? null
                    : l10n.screenTimeMostly(summary.topWaste.first.label),
                accent: tokens.dangerColor,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PremiumStatTile(
                icon: Icons.lock_open_rounded,
                title: l10n.screenTimeUnlocks,
                value: focusDigits(l10n, summary.unlocks),
                subtitle: l10n.screenTimeTotal(_ms(l10n, summary.totalMs)),
                accent: tokens.infoColor,
              ),
            ),
          ],
        ),
        if (summary.hasFocusBlocks || summary.hasPrayerWindows) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              if (summary.hasFocusBlocks)
                Expanded(
                  child: PremiumStatTile(
                    icon: Icons.school_rounded,
                    title: l10n.screenTimeInBlocks,
                    value: _ms(l10n, summary.inFocusBlocksMs),
                    accent: tokens.warningColor,
                  ),
                ),
              if (summary.hasFocusBlocks && summary.hasPrayerWindows)
                const SizedBox(width: AppSpacing.sm),
              if (summary.hasPrayerWindows)
                Expanded(
                  child: PremiumStatTile(
                    icon: Icons.mosque_rounded,
                    title: l10n.screenTimeInPrayer,
                    value: _ms(l10n, summary.inPrayerMs),
                    accent: tokens.prayerAccent,
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        for (final app in apps)
          PremiumListCard(
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: tokens.cardBackgroundSoft,
              child: Text(
                app.label.isEmpty ? '?' : app.label.characters.first,
                style: textTheme.labelLarge,
              ),
            ),
            title: app.label,
            subtitle:
                '${_ms(l10n, app.ms)} · ${_kindName(l10n, kindOf(app, overrides))}',
            trailing: PopupMenuButton<AppKind>(
              tooltip: l10n.screenTimeChangeKind,
              icon: const Icon(Icons.tune_rounded),
              onSelected: (kind) => ref
                  .read(appKindOverridesProvider.notifier)
                  .set(app.packageName, kind),
              itemBuilder: (_) => [
                for (final kind in AppKind.values)
                  CheckedPopupMenuItem(
                    value: kind,
                    checked: kindOf(app, overrides) == kind,
                    child: Text(_kindName(l10n, kind)),
                  ),
              ],
            ),
          ),
        if (used.length > 6)
          TextButton(
            onPressed: () => setState(() => _showAll = !_showAll),
            child: Text(
              _showAll ? l10n.screenTimeShowLess : l10n.screenTimeShowAll,
            ),
          ),
        Text(
          l10n.screenTimePrivacy,
          style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
        ),
      ],
    );
  }
}

String _kindName(AppLocalizations l10n, AppKind kind) => switch (kind) {
  AppKind.work => l10n.screenTimeKindWork,
  AppKind.neutral => l10n.screenTimeKindNeutral,
  AppKind.waste => l10n.screenTimeKindWaste,
};

/// One line for the muhasabah page (today and yesterday only: the phone
/// keeps usage for a few days).
class ReflectionScreenTimeLine extends ConsumerWidget {
  const ReflectionScreenTimeLine({required this.date, super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (today.difference(date).inDays > 1) return const SizedBox.shrink();
    final summary = ref.watch(screenTimeSummaryProvider(date)).value;
    if (summary == null || summary.wasteMs < 60000) {
      return const SizedBox.shrink();
    }
    final parts = <String>[
      summary.topWaste.isEmpty
          ? l10n.screenTimeLineWaste(_ms(l10n, summary.wasteMs))
          : l10n.screenTimeLineWasteMostly(
              _ms(l10n, summary.wasteMs),
              summary.topWaste.first.label,
            ),
      if (summary.hasFocusBlocks && summary.inFocusBlocksMs >= 60000)
        l10n.screenTimeLineBlocks(_ms(l10n, summary.inFocusBlocksMs)),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: PremiumInfoStrip(
        icon: Icons.phone_android_rounded,
        accent: tokens.warningColor,
        child: Text(parts.join('; ')),
      ),
    );
  }
}
