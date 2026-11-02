import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../focus/presentation/focus_text.dart';
import '../../screen_time/domain/screen_time_rules.dart';
import '../../screen_time/presentation/screen_time_providers.dart';
import '../../settings/presentation/widgets/settings_detail_scaffold.dart';
import '../domain/salah_lock.dart';
import 'salah_lock_providers.dart';

String _time(BuildContext context, DateTime at) =>
    AppTimeFormatter.formatTimeOfDay(
      TimeOfDay.fromDateTime(at),
      AppLocalizations.of(context).localeName,
    );

/// Salah lock settings (phase 5a): master switch, the two permissions,
/// each prayer's range and the locked apps.
class SalahLockScreen extends ConsumerStatefulWidget {
  const SalahLockScreen({super.key});

  @override
  ConsumerState<SalahLockScreen> createState() => _SalahLockScreenState();
}

class _SalahLockScreenState extends ConsumerState<SalahLockScreen>
    with WidgetsBindingObserver {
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
    // Back from a settings page: read both permissions again.
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(screenTimeAccessProvider);
      ref.invalidate(overlayPermissionProvider);
    }
  }

  Future<void> _save(SalahLockSettings settings) =>
      saveSalahLockSettings(ref, settings);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(salahLockSettingsNowProvider);
    final usage = ref.watch(screenTimeAccessProvider).value ?? false;
    final overlay = ref.watch(overlayPermissionProvider).value ?? false;
    final ranges = ref.watch(salahLockTodayRangesProvider).value ?? const {};
    final blocked = ref.watch(salahLockBlockedProvider).value;

    return SettingsDetailScaffold(
      title: l10n.salahLockTitle,
      subtitle: l10n.salahLockSubtitle,
      icon: Icons.mosque_rounded,
      accent: tokens.prayerAccent,
      children: [
        PremiumCard(
          accent: tokens.prayerAccent,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.salahLockIntro,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: settings.on,
                activeThumbColor: tokens.prayerAccent,
                title: Text(
                  l10n.salahLockMasterSwitch,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onChanged: (on) => _save(settings.copyWith(on: on)),
              ),
              if (settings.on && !(usage && overlay))
                Text(
                  l10n.salahLockNeedsPermission,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.warningColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumSectionTitle(label: l10n.salahLockPermissionsTitle),
        const SizedBox(height: AppSpacing.sm),
        _PermissionRow(
          label: l10n.salahLockPermUsage,
          granted: usage,
          onAllow: () =>
              ref.read(screenTimeApiProvider).openUsageAccessSettings(),
        ),
        const SizedBox(height: AppSpacing.sm),
        _PermissionRow(
          label: l10n.salahLockPermOverlay,
          granted: overlay,
          onAllow: () => ref.read(salahLockApiProvider).openOverlaySettings(),
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumSectionTitle(label: l10n.salahLockPrayersTitle),
        const SizedBox(height: AppSpacing.sm),
        for (final prayer in salahLockPrayers) ...[
          _PrayerRuleCard(
            prayer: prayer,
            rule: settings.ruleOf(prayer),
            today: ranges[prayer],
            onChanged: (rule) => _save(settings.withRule(prayer, rule)),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.md),
        PremiumSectionTitle(label: l10n.salahLockAppsTitle),
        const SizedBox(height: AppSpacing.sm),
        PremiumCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          onTap: () => showSalahLockAppsSheet(context),
          child: Row(
            children: [
              Icon(Icons.apps_rounded, color: tokens.prayerAccent),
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
                  color: tokens.prayerAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumInfoStrip(
          icon: Icons.lock_clock_rounded,
          accent: tokens.prayerAccent,
          child: Text(l10n.salahLockUnlockRule, style: textTheme.bodySmall),
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumInfoStrip(
          icon: Icons.phone_android_rounded,
          accent: tokens.textMuted,
          child: Text(l10n.salahLockPhoneOnly, style: textTheme.bodySmall),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.label,
    required this.granted,
    required this.onAllow,
  });

  final String label;
  final bool granted;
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
              accentColor: tokens.prayerAccent,
              onPressed: onAllow,
            ),
        ],
      ),
    );
  }
}

class _PrayerRuleCard extends ConsumerWidget {
  const _PrayerRuleCard({
    required this.prayer,
    required this.rule,
    required this.today,
    required this.onChanged,
  });

  final String prayer;
  final SalahLockRule rule;
  final SalahLockWindow? today;
  final ValueChanged<SalahLockRule> onChanged;

  String _offsetLabel(AppLocalizations l10n, int offset) {
    if (offset == 0) return l10n.salahLockOffsetAt;
    final m = focusDigits(l10n, offset.abs());
    return offset > 0
        ? l10n.salahLockOffsetAfter(m)
        : l10n.salahLockOffsetBefore(m);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final noJamaah =
        rule.anchor == SalahLockAnchor.jamaah &&
        ref.watch(salahLockHasJamaahProvider(prayer)).value == false;
    final window = today;

    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      accent: rule.on ? tokens.prayerAccent : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      salahLockPrayerName(l10n, prayer),
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (window != null)
                      Text(
                        l10n.salahLockTodayRange(
                          _time(context, window.start),
                          _time(context, window.end),
                        ),
                        style: textTheme.bodySmall?.copyWith(
                          color: rule.on
                              ? tokens.textSecondary
                              : tokens.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: rule.on,
                activeThumbColor: tokens.prayerAccent,
                onChanged: (on) => onChanged(rule.copyWith(on: on)),
              ),
            ],
          ),
          if (rule.on) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                PremiumSelectablePill(
                  label: l10n.salahLockFromStart,
                  selected: rule.anchor == SalahLockAnchor.start,
                  accent: tokens.prayerAccent,
                  dense: true,
                  onTap: () =>
                      onChanged(rule.copyWith(anchor: SalahLockAnchor.start)),
                ),
                PremiumSelectablePill(
                  label: l10n.salahLockFromJamaah,
                  selected: rule.anchor == SalahLockAnchor.jamaah,
                  accent: tokens.prayerAccent,
                  dense: true,
                  onTap: () =>
                      onChanged(rule.copyWith(anchor: SalahLockAnchor.jamaah)),
                ),
              ],
            ),
            if (noJamaah) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.salahLockNoJamaah,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.warningColor,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            _Stepper(
              label: l10n.salahLockStarts,
              value: _offsetLabel(l10n, rule.startOffset),
              canDown: rule.startOffset > -60,
              canUp: rule.startOffset < 120,
              onDown: () => onChanged(
                rule.copyWith(
                  startOffset: (rule.startOffset - 5).clamp(-60, 120),
                ),
              ),
              onUp: () => onChanged(
                rule.copyWith(
                  startOffset: (rule.startOffset + 5).clamp(-60, 120),
                ),
              ),
            ),
            _Stepper(
              label: l10n.salahLockLength,
              value: l10n.salahLockMinutes(focusDigits(l10n, rule.length)),
              canDown: rule.length > 5,
              canUp: rule.length < 180,
              onDown: () => onChanged(
                rule.copyWith(length: (rule.length - 5).clamp(5, 180)),
              ),
              onUp: () => onChanged(
                rule.copyWith(length: (rule.length + 5).clamp(5, 180)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.canDown,
    required this.canUp,
    required this.onDown,
    required this.onUp,
  });

  final String label;
  final String value;
  final bool canDown;
  final bool canUp;
  final VoidCallback onDown;
  final VoidCallback onUp;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
        ),
        IconButton(
          onPressed: canDown ? onDown : null,
          icon: const Icon(Icons.remove_circle_outline_rounded),
          color: tokens.prayerAccent,
          visualDensity: VisualDensity.compact,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 96),
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          onPressed: canUp ? onUp : null,
          icon: const Icon(Icons.add_circle_outline_rounded),
          color: tokens.prayerAccent,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

/// Picks the locked apps: every app a launcher shows, time-wasting ones
/// ticked by default.
Future<void> showSalahLockAppsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => const _SalahLockAppsSheet(),
  );
}

class _SalahLockAppsSheet extends ConsumerStatefulWidget {
  const _SalahLockAppsSheet();

  @override
  ConsumerState<_SalahLockAppsSheet> createState() =>
      _SalahLockAppsSheetState();
}

class _SalahLockAppsSheetState extends ConsumerState<_SalahLockAppsSheet> {
  final _search = TextEditingController();
  String _query = '';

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

  /// Locked apps first in the order the sheet opened with, so ticking does
  /// not make rows jump.
  List<String>? _order;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final apps = ref.watch(launchableAppsProvider).value;
    final blocked = ref.watch(salahLockBlockedProvider).value;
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
          children.add(PremiumLoadingCard(accentColor: tokens.prayerAccent));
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
                activeColor: tokens.prayerAccent,
                title: Text(app.label),
                onChanged: (locked) => ref
                    .read(salahLockAppsProvider.notifier)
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

/// The salah lock line on the Time tab: state and the next lock; opens the
/// settings page. Android only.
class SalahLockTimeCard extends ConsumerWidget {
  const SalahLockTimeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(salahLockSettingsNowProvider);
    final windows = ref.watch(salahLockWindowsProvider).value ?? const [];
    final now = DateTime.now();
    final next = windows.where((w) => w.end.isAfter(now)).firstOrNull;
    final String line;
    if (!settings.on) {
      line = l10n.salahLockCardOff;
    } else if (next != null) {
      line = l10n.salahLockCardNext(
        next.start.isAfter(now) ? _time(context, next.start) : '…',
      );
    } else {
      line = l10n.salahLockCardOn;
    }
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SalahLockScreen())),
      child: Row(
        children: [
          Icon(Icons.mosque_rounded, color: tokens.prayerAccent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.salahLockTitle,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  line,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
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
