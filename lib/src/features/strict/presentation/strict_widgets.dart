import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/feature_flags.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../focus/presentation/focus_text.dart';
import '../../mentor/presentation/mentor_unlock.dart';
import '../../screen_time/domain/screen_time_rules.dart';
import '../../screen_time/presentation/screen_time_providers.dart';
import '../domain/focus_lock.dart';
import 'salah_lock_providers.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';

/// Parts shared by the salah lock (5a) and the focus lock (5b) pages.

String strictTime(BuildContext context, DateTime at) =>
    AppTimeFormatter.formatTimeOfDay(
      TimeOfDay.fromDateTime(at),
      AppLocalizations.of(context).localeName,
    );

/// Both permissions are given (usage access and display over other apps).
final strictPermissionsGrantedProvider = Provider<bool>((ref) {
  final usage = ref.watch(screenTimeAccessProvider).value ?? false;
  final overlay = ref.watch(overlayPermissionProvider).value ?? false;
  return usage && overlay;
});

/// "Do Not Disturb access" (phase 5c).
final dndAccessProvider = FutureProvider<bool>((ref) {
  return ref.watch(salahLockApiProvider).hasDndAccess();
});

/// Re-reads the permissions (back from a settings page).
void refreshStrictPermissions(WidgetRef ref) {
  ref.invalidate(screenTimeAccessProvider);
  ref.invalidate(overlayPermissionProvider);
  ref.invalidate(dndAccessProvider);
}

/// "Do Not Disturb during the lock": the switch, and the access when it is
/// missing.
class StrictDndTile extends ConsumerWidget {
  const StrictDndTile({
    required this.value,
    required this.onChanged,
    required this.accent,
    super.key,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final access = ref.watch(dndAccessProvider).value ?? false;
    return PremiumCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: value,
            activeThumbColor: accent,
            secondary: Icon(Icons.do_not_disturb_on_rounded, color: accent),
            title: Text(l10n.strictDndTitle),
            subtitle: Text(
              l10n.strictDndHint,
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
            onChanged: onChanged,
          ),
          if (value && !access)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: tokens.warningColor,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.strictDndNeedsAccess,
                      style: textTheme.bodySmall,
                    ),
                  ),
                  PremiumPillButton(
                    label: l10n.salahLockAllow,
                    accentColor: accent,
                    onPressed: () =>
                        ref.read(salahLockApiProvider).openDndSettings(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// "Needed on this phone": usage access and display over other apps.
class StrictPermissionSection extends ConsumerWidget {
  const StrictPermissionSection({required this.accent, super.key});

  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final usage = ref.watch(screenTimeAccessProvider).value ?? false;
    final overlay = ref.watch(overlayPermissionProvider).value ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PremiumSectionTitle(label: l10n.salahLockPermissionsTitle),
        const SizedBox(height: AppSpacing.sm),
        _PermissionRow(
          label: l10n.salahLockPermUsage,
          granted: usage,
          accent: accent,
          onAllow: () =>
              ref.read(screenTimeApiProvider).openUsageAccessSettings(),
        ),
        const SizedBox(height: AppSpacing.sm),
        _PermissionRow(
          label: l10n.salahLockPermOverlay,
          granted: overlay,
          accent: accent,
          onAllow: () => ref.read(salahLockApiProvider).openOverlaySettings(),
        ),
      ],
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.label,
    required this.granted,
    required this.accent,
    required this.onAllow,
  });

  final String label;
  final bool granted;
  final Color accent;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return PremiumCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(
            granted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            color: granted ? tokens.successColor : tokens.warningColor,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(label, style: textTheme.bodyMedium)),
          const SizedBox(width: AppSpacing.sm),
          if (granted)
            Text(
              l10n.salahLockAllowed,
              style: textTheme.labelMedium?.copyWith(
                color: tokens.successColor,
              ),
            )
          else
            PremiumPillButton(
              label: l10n.salahLockAllow,
              accentColor: accent,
              onPressed: onAllow,
            ),
        ],
      ),
    );
  }
}

/// "Apps that are locked": the count and "Change" (opens the picker).
class StrictLockedAppsCard extends ConsumerWidget {
  const StrictLockedAppsCard({
    required this.blockedProvider,
    required this.choiceProvider,
    required this.accent,
    super.key,
  });

  final FutureProvider<Set<String>> blockedProvider;
  final NotifierProvider<LockApps, LockAppChoice> choiceProvider;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final blocked = ref.watch(blockedProvider).value;
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: () => showLockAppsSheet(
        context,
        blockedProvider: blockedProvider,
        choiceProvider: choiceProvider,
        accent: accent,
      ),
      child: Row(
        children: [
          Icon(Icons.apps_rounded, color: accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  blocked == null
                      ? '…'
                      : l10n.salahLockAppsCount(
                          focusDigits(l10n, blocked.length),
                        ),
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.salahLockAppsHint,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            l10n.salahLockAppsEdit,
            style: textTheme.labelLarge?.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Picks a lock's apps: every app a launcher shows, time-wasting ones
/// ticked by default.
Future<void> showLockAppsSheet(
  BuildContext context, {
  required FutureProvider<Set<String>> blockedProvider,
  required NotifierProvider<LockApps, LockAppChoice> choiceProvider,
  required Color accent,
}) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => _LockAppsSheet(
      blockedProvider: blockedProvider,
      choiceProvider: choiceProvider,
      accent: accent,
    ),
  );
}

class _LockAppsSheet extends ConsumerStatefulWidget {
  const _LockAppsSheet({
    required this.blockedProvider,
    required this.choiceProvider,
    required this.accent,
  });

  final FutureProvider<Set<String>> blockedProvider;
  final NotifierProvider<LockApps, LockAppChoice> choiceProvider;
  final Color accent;

  @override
  ConsumerState<_LockAppsSheet> createState() => _LockAppsSheetState();
}

class _LockAppsSheetState extends ConsumerState<_LockAppsSheet> {
  final _search = TextEditingController();
  String _query = '';

  /// Locked apps first in the order the sheet opened with, so ticking does
  /// not make rows jump.
  List<String>? _order;

  @override
  void initState() {
    super.initState();
    _search.addListener(() {
      final value = _search.text.trim();
      if (value != _query) setState(() => _query = value);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final apps = ref.watch(launchableAppsProvider).value;
    final blocked = ref.watch(widget.blockedProvider).value;
    final kinds = ref.watch(appKindOverridesProvider);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, controller) {
        final children = <Widget>[
          const SizedBox(height: AppSpacing.sm),
          PremiumSearchField(
            controller: _search,
            hintText: l10n.salahLockAppsSearch,
          ),
          const SizedBox(height: AppSpacing.sm),
        ];
        if (apps == null || blocked == null) {
          children.add(PremiumLoadingCard(accentColor: widget.accent));
        } else if (apps.isEmpty) {
          children.add(
            PremiumEmptyState(
              icon: Icons.apps_rounded,
              title: l10n.salahLockAppsEmpty,
              body: l10n.salahLockAppsHint,
            ),
          );
        } else {
          final byPackage = {for (final a in apps) a.packageName: a};
          _order ??= [
            ...apps.where((a) => blocked.contains(a.packageName)),
            ...apps.where((a) => !blocked.contains(a.packageName)),
          ].map((a) => a.packageName).toList();
          final q = _query.toLowerCase();
          for (final pkg in _order!) {
            final app = byPackage[pkg];
            if (app == null) continue;
            if (q.isNotEmpty && !app.label.toLowerCase().contains(q)) continue;
            final byDefault = kindOf(app, kinds) == AppKind.waste;
            children.add(
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: blocked.contains(pkg),
                activeColor: widget.accent,
                secondary: AppIconImage(packageName: pkg),
                title: Text(app.label),
                onChanged: (locked) => ref
                    .read(widget.choiceProvider.notifier)
                    .set(pkg, locked: locked ?? false, byDefault: byDefault),
              ),
            );
          }
        }
        return PremiumBottomSheet(
          controller: controller,
          title: l10n.salahLockAppsTitle,
          subtitle: l10n.salahLockAppsHint,
          children: children,
        );
      },
    );
  }
}

/// An installed app's launcher icon; a plain app glyph until it loads or
/// when the phone gives none.
class AppIconImage extends ConsumerWidget {
  const AppIconImage({required this.packageName, this.size = 36, super.key});

  final String packageName;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(appIconProvider(packageName)).value;
    return SizedBox.square(
      dimension: size,
      child: bytes == null
          ? Icon(
              Icons.android_rounded,
              size: size * 0.7,
              color: context.tokens.textMuted,
            )
          : Image.memory(
              bytes,
              width: size,
              height: size,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
            ),
    );
  }
}

/// The difficulty choice of a lock with its rule (phase 6c-2 adds hard,
/// shown only with a mentor's code on this phone). Leaving hard waits 5
/// minutes first.
class StrictDifficultyPicker extends ConsumerWidget {
  const StrictDifficultyPicker({
    required this.value,
    required this.accent,
    required this.onChanged,
    this.levels = StrictDifficulty.values,
    this.mediumRule,
    super.key,
  });

  final StrictDifficulty value;
  final Color accent;
  final ValueChanged<StrictDifficulty> onChanged;
  final List<StrictDifficulty> levels;

  /// The medium rule text when it differs (the salah lock's).
  final String? mediumRule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final available = ref.watch(hardModeAvailableProvider);
    final effective = value.effective(hasMentorCode: available);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final d in levels)
              if (d != StrictDifficulty.hard || available || value == d)
                PremiumSelectablePill(
                  label: switch (d) {
                    StrictDifficulty.soft => l10n.focusLockSoft,
                    StrictDifficulty.medium => l10n.focusLockMedium,
                    StrictDifficulty.hard => l10n.hardLevel,
                  },
                  selected: value == d,
                  accent: accent,
                  onTap: () async {
                    if (d == value) return;
                    if (value == StrictDifficulty.hard &&
                        !await confirmLeaveHardMode(context)) {
                      return;
                    }
                    onChanged(d);
                  },
                ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumInfoStrip(
          icon: effective == StrictDifficulty.hard
              ? Icons.key_rounded
              : Icons.lock_clock_rounded,
          accent: accent,
          child: Text(switch (effective) {
            StrictDifficulty.soft => l10n.focusLockSoftRule,
            StrictDifficulty.medium => mediumRule ?? l10n.focusLockMediumRule,
            StrictDifficulty.hard => l10n.hardRule,
          }, style: textTheme.bodySmall),
        ),
        if (value == StrictDifficulty.hard && !available)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              l10n.hardInactive,
              style: textTheme.bodySmall?.copyWith(color: tokens.warningColor),
            ),
          )
        // The mentor page is hidden in this release, so there is nothing to
        // point to.
        else if (FeatureFlags.mentor &&
            !available &&
            levels.contains(StrictDifficulty.hard))
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              l10n.hardNeedsMentor,
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          ),
      ],
    );
  }
}
