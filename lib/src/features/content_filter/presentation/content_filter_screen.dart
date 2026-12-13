import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../mentor/presentation/mentor_unlock.dart';
import '../../settings/presentation/widgets/settings_detail_scaffold.dart';
import '../../strict/domain/focus_lock.dart';
import '../../strict/presentation/strict_widgets.dart';
import '../data/content_filter_api.dart';
import '../domain/content_filter_settings.dart';
import 'content_filter_providers.dart';

/// Settings → Focus & locks → Content filter: the DNS filter (local VPN)
/// with SafeSearch and YouTube's Restricted Mode, short videos, browser
/// words, how hard it is to turn off, the filter's state, and the Private
/// DNS guide.
class ContentFilterScreen extends ConsumerStatefulWidget {
  const ContentFilterScreen({super.key});

  @override
  ConsumerState<ContentFilterScreen> createState() =>
      _ContentFilterScreenState();
}

class _ContentFilterScreenState extends ConsumerState<ContentFilterScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Back from Android's settings or the VPN dialog: read the state again.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(contentFilterStatusProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  ContentFilterApi get _api => ref.read(contentFilterApiProvider);

  bool get _hard =>
      ref
          .read(contentFilterSettingsNowProvider)
          .difficulty
          .effective(hasMentorCode: ref.read(hardModeAvailableProvider)) ==
      StrictDifficulty.hard;

  /// Saves [next]; making the filter weaker waits first in hard mode.
  Future<void> _update(ContentFilterSettings next) async {
    final current = ref.read(contentFilterSettingsNowProvider);
    if (_hard &&
        current.isWeakenedBy(next) &&
        !await confirmLeaveHardMode(context)) {
      return;
    }
    await saveContentFilterSettings(ref, next);
    ref.invalidate(contentFilterStatusProvider);
  }

  Future<void> _setDns(bool on) async {
    final current = ref.read(contentFilterSettingsNowProvider);
    if (!on) return _update(current.copyWith(on: false));
    if (!await _askVpn()) return;
    await _update(current.copyWith(on: true));
  }

  /// The disclosure, then Android's VPN dialog. True once allowed.
  Future<bool> _askVpn() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final status = ref.read(contentFilterStatusProvider).value;
    if (status?.vpnPrepared != true) {
      final agreed = await _disclosure(
        l10n.contentFilterVpnDisclosureTitle,
        l10n.contentFilterVpnDisclosureBody,
      );
      if (!agreed) return false;
    }
    final allowed = await _api.prepareVpn();
    if (!allowed) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.contentFilterVpnDenied)),
      );
    }
    ref.invalidate(contentFilterStatusProvider);
    return allowed;
  }

  /// Short videos and words need the accessibility service.
  Future<void> _updateNeedingAccessibility(ContentFilterSettings next) async {
    await _update(next);
    if (!mounted || !next.needsAccessibility) return;
    final status = ref.read(contentFilterStatusProvider).value;
    if (status?.accessibility == true) return;
    await _giveAccessibility();
  }

  Future<void> _giveAccessibility() async {
    final l10n = AppLocalizations.of(context);
    final agreed = await _disclosure(
      l10n.contentFilterA11yDisclosureTitle,
      l10n.contentFilterA11yDisclosureBody,
    );
    if (agreed) await _api.openAccessibilitySettings();
  }

  /// Play asks for a clear disclosure right before the system dialog.
  Future<bool> _disclosure(String title, String body) async {
    final l10n = AppLocalizations.of(context);
    final agreed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.alarmGuardDisclosureDecline),
          ),
          FilledButton(
            key: const ValueKey('content-filter-agree'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.alarmGuardDisclosureAgree),
          ),
        ],
      ),
    );
    return agreed ?? false;
  }

  /// The filter stopped (another VPN, Settings): ask again and resend.
  Future<void> _restart() async {
    if (!await _askVpn()) return;
    final config = await ref.read(contentFilterConfigProvider.future);
    await _api.setConfig(config);
    await _api.retry();
    ref.invalidate(contentFilterStatusProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.primaryAccent;
    final settings = ref.watch(contentFilterSettingsNowProvider);
    final status =
        ref.watch(contentFilterStatusProvider).value ??
        const ContentFilterStatus();
    String n(int value) =>
        AppNumberFormatter.localizeDigits('$value', l10n.localeName);
    final muted = textTheme.bodySmall?.copyWith(color: tokens.textSecondary);

    Widget switchRow({
      required String title,
      String? subtitle,
      required bool value,
      required ValueChanged<bool>? onChanged,
      Key? key,
    }) => SwitchListTile.adaptive(
      key: key,
      contentPadding: EdgeInsets.zero,
      value: value,
      activeThumbColor: accent,
      title: Text(
        title,
        style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: subtitle == null ? null : Text(subtitle, style: muted),
      onChanged: onChanged,
    );

    return SettingsDetailScaffold(
      title: l10n.contentFilterTitle,
      subtitle: l10n.contentFilterSubtitle,
      icon: Icons.shield_rounded,
      accent: accent,
      children: [
        PremiumCard(
          accent: accent,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.contentFilterIntro,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              switchRow(
                key: const ValueKey('content-filter-dns'),
                title: l10n.contentFilterDnsSwitch,
                subtitle: l10n.contentFilterDnsHint,
                value: settings.on,
                onChanged: _setDns,
              ),
              switchRow(
                title: l10n.contentFilterSafeSearch,
                value: settings.safeSearch,
                onChanged: settings.on
                    ? (v) => _update(settings.copyWith(safeSearch: v))
                    : null,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(l10n.contentFilterYoutubeTitle, style: textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final y in YoutubeRestriction.values)
                    PremiumSelectablePill(
                      label: switch (y) {
                        YoutubeRestriction.off => l10n.contentFilterYoutubeOff,
                        YoutubeRestriction.moderate =>
                          l10n.contentFilterYoutubeModerate,
                        YoutubeRestriction.strict =>
                          l10n.contentFilterYoutubeStrict,
                      },
                      selected: settings.youtube == y,
                      enabled: settings.on,
                      accent: accent,
                      onTap: () => _update(settings.copyWith(youtube: y)),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(l10n.contentFilterYoutubeHint, style: muted),
            ],
          ),
        ),
        if (settings.on) ...[
          const SizedBox(height: AppSpacing.lg),
          PremiumSectionTitle(label: l10n.contentFilterStatusTitle),
          const SizedBox(height: AppSpacing.sm),
          _StatusCard(status: status, onRestart: _restart),
        ],
        const SizedBox(height: AppSpacing.lg),
        PremiumSectionTitle(label: l10n.contentFilterShortsTitle),
        const SizedBox(height: AppSpacing.sm),
        PremiumCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.contentFilterShortsHint, style: muted),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final mode in ShortsMode.values)
                    PremiumSelectablePill(
                      key: ValueKey('content-filter-shorts-${mode.value}'),
                      label: switch (mode) {
                        ShortsMode.off => l10n.contentFilterShortsOff,
                        ShortsMode.block => l10n.contentFilterShortsBlock,
                        ShortsMode.limit => l10n.contentFilterShortsLimit,
                      },
                      selected: settings.shorts == mode,
                      accent: accent,
                      onTap: () => _updateNeedingAccessibility(
                        settings.copyWith(shorts: mode),
                      ),
                    ),
                ],
              ),
              if (settings.shorts == ShortsMode.limit) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      onPressed: settings.shortsMinutes > shortsMinMinutes
                          ? () => _update(
                              settings.copyWith(
                                shortsMinutes:
                                    settings.shortsMinutes - shortsStepMinutes,
                              ),
                            )
                          : null,
                    ),
                    Expanded(
                      child: Text(
                        l10n.contentFilterShortsMinutes(
                          n(settings.shortsMinutes),
                        ),
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      onPressed: settings.shortsMinutes < shortsMaxMinutes
                          ? () => _update(
                              settings.copyWith(
                                shortsMinutes:
                                    settings.shortsMinutes + shortsStepMinutes,
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ],
              if (settings.shorts != ShortsMode.off)
                Text(
                  l10n.contentFilterShortsToday(n(status.shortsMinutesToday)),
                  style: muted,
                ),
              const Divider(height: AppSpacing.xl),
              switchRow(
                key: const ValueKey('content-filter-keywords'),
                title: l10n.contentFilterKeywords,
                subtitle: l10n.contentFilterKeywordsHint,
                value: settings.keywords,
                onChanged: (v) =>
                    _updateNeedingAccessibility(settings.copyWith(keywords: v)),
              ),
              if (settings.needsAccessibility) ...[
                const SizedBox(height: AppSpacing.xs),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.accessibility_new_rounded,
                    color: status.accessibility
                        ? tokens.successColor
                        : tokens.warningColor,
                  ),
                  title: Text(l10n.contentFilterAccessibilityTitle),
                  subtitle: Text(
                    status.accessibility
                        ? l10n.permissionGiven
                        : l10n.contentFilterAccessibilityNeed,
                    style: muted,
                  ),
                  trailing: status.accessibility
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: tokens.successColor,
                        )
                      : FilledButton.tonal(
                          onPressed: _giveAccessibility,
                          child: Text(l10n.permissionGive),
                        ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumSectionTitle(label: l10n.focusLockDifficultyTitle),
        const SizedBox(height: AppSpacing.sm),
        StrictDifficultyPicker(
          value: settings.difficulty,
          accent: accent,
          onChanged: (d) => _update(settings.copyWith(difficulty: d)),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(l10n.contentFilterHardHint, style: muted),
        const SizedBox(height: AppSpacing.lg),
        _PrivateDnsCard(status: status),
        const SizedBox(height: AppSpacing.lg),
        PremiumInfoStrip(
          icon: Icons.info_outline_rounded,
          accent: tokens.textMuted,
          child: Text(l10n.contentFilterLimits, style: textTheme.bodySmall),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _StatusCard extends ConsumerWidget {
  const _StatusCard({required this.status, required this.onRestart});

  final ContentFilterStatus status;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: tokens.textSecondary);
    final running = status.vpnRunning;
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: running ? null : onRestart,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                running ? Icons.verified_user_rounded : Icons.gpp_bad_rounded,
                color: running ? tokens.successColor : tokens.warningColor,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  running
                      ? l10n.contentFilterRunning
                      : status.otherVpn
                      ? l10n.contentFilterOtherVpn
                      : status.selfTestFailed
                      ? l10n.contentFilterSelfTestFailed
                      : l10n.contentFilterStopped,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (running) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.contentFilterBlockedToday(
                AppNumberFormatter.localizeDigits(
                  '${status.blockedToday}',
                  l10n.localeName,
                ),
              ),
              style: muted,
            ),
          ],
          const Divider(height: AppSpacing.lg),
          Text(
            l10n.contentFilterAlwaysOnTitle,
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.contentFilterAlwaysOnBody, style: muted),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () =>
                  ref.read(contentFilterApiProvider).openVpnSettings(),
              icon: const Icon(Icons.vpn_lock_rounded),
              label: Text(l10n.contentFilterOpenVpnSettings),
            ),
          ),
        ],
      ),
    );
  }
}

/// The guide for Android's own Private DNS (works without the app too).
class _PrivateDnsCard extends ConsumerWidget {
  const _PrivateDnsCard({required this.status});

  final ContentFilterStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: tokens.textSecondary);
    final host = familyPrivateDnsHosts.first;
    final kind = status.privateDns;
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.contentFilterPrivateDnsTitle,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.contentFilterPrivateDnsBody, style: muted),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  host,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.primaryAccent,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(ClipboardData(text: host));
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.contentFilterPrivateDnsCopied)),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text(l10n.contentFilterPrivateDnsCopy),
              ),
            ],
          ),
          if (kind == PrivateDnsKind.family)
            Text(
              l10n.contentFilterPrivateDnsFamily,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.successColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (kind == PrivateDnsKind.other)
            Text(
              l10n.contentFilterPrivateDnsOther(status.privateDnsHost ?? ''),
              style: textTheme.bodySmall?.copyWith(
                color: tokens.warningColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () =>
                  ref.read(contentFilterApiProvider).openPrivateDnsSettings(),
              icon: const Icon(Icons.settings_rounded),
              label: Text(l10n.contentFilterPrivateDnsOpen),
            ),
          ),
        ],
      ),
    );
  }
}

/// The locks page's state line for the content filter.
String contentFilterSummary(
  ContentFilterSettings settings,
  AppLocalizations l10n,
) {
  if (!settings.anyOn) return l10n.contentFilterSubtitle;
  final parts = [
    l10n.lockStatusOn,
    if (settings.on) l10n.contentFilterDnsSwitch,
    if (settings.shorts == ShortsMode.block) l10n.contentFilterShortsTitle,
    if (settings.shorts == ShortsMode.limit)
      '${l10n.contentFilterShortsTitle}: ${l10n.contentFilterShortsMinutes(AppNumberFormatter.localizeDigits('${settings.shortsMinutes}', l10n.localeName))}',
  ];
  return parts.join(' · ');
}
